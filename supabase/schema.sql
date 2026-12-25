-- CRYPTEX AI — Supabase foundation
-- Run in Supabase SQL Editor. Replace the owner UUID in the final bootstrap statement.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  bio text not null default '',
  telegram text not null default '',
  referral_code text not null unique default upper(substr(encode(gen_random_bytes(8),'hex'),1,10)),
  referred_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','support')),
  granted_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create table if not exists public.referrals (
  id uuid primary key default gen_random_uuid(),
  referrer_id uuid not null references public.profiles(id) on delete cascade,
  referred_user_id uuid not null unique references public.profiles(id) on delete cascade,
  status text not null default 'registered' check (status in ('registered','qualified','rewarded','cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  subject text not null check (char_length(subject) between 3 and 160),
  status text not null default 'open' check (status in ('open','in_progress','answered','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.support_messages (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.support_tickets(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 5000),
  created_at timestamptz not null default now()
);

create or replace function public.has_role(target_user uuid, required_role text)
returns boolean language sql stable security definer
set search_path = '' as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role = required_role
  );
$$;

create or replace function public.is_staff(target_user uuid)
returns boolean language sql stable security definer
set search_path = '' as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role in ('owner','admin','support')
  );
$$;

-- SECURITY DEFINER role helpers are only callable by authenticated sessions.
revoke all on function public.has_role(uuid, text) from public, anon;
revoke all on function public.is_staff(uuid) from public, anon;
grant execute on function public.has_role(uuid, text) to authenticated;
grant execute on function public.is_staff(uuid) to authenticated;

create or replace function public.touch_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_touch_updated_at on public.profiles;
create trigger profiles_touch_updated_at before update on public.profiles
for each row execute function public.touch_updated_at();
drop trigger if exists tickets_touch_updated_at on public.support_tickets;
create trigger tickets_touch_updated_at before update on public.support_tickets
for each row execute function public.touch_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'full_name', split_part(new.email,'@',1), 'Trader'))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.referrals enable row level security;
alter table public.support_tickets enable row level security;
alter table public.support_messages enable row level security;

drop policy if exists "profiles read own or staff" on public.profiles;
create policy "profiles read own or staff" on public.profiles for select to authenticated
using (id = auth.uid() or public.is_staff(auth.uid()));
drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own" on public.profiles for update to authenticated
using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "roles read own or owner" on public.user_roles;
create policy "roles read own or owner" on public.user_roles for select to authenticated
using (user_id = auth.uid() or public.has_role(auth.uid(),'owner'));
-- No client insert/update/delete policy for user_roles. Role assignment must be owner-only server-side.

drop policy if exists "referrals read participant or staff" on public.referrals;
create policy "referrals read participant or staff" on public.referrals for select to authenticated
using (referrer_id = auth.uid() or referred_user_id = auth.uid() or public.is_staff(auth.uid()));
drop policy if exists "referrals insert own referral" on public.referrals;
-- Referral attribution is preview-only and must be created by a trusted server workflow.
drop policy if exists "referrals insert own referral" on public.referrals;
revoke insert on public.referrals from public, anon, authenticated;

drop policy if exists "tickets read owner or staff" on public.support_tickets;
create policy "tickets read owner or staff" on public.support_tickets for select to authenticated
using (user_id = auth.uid() or public.is_staff(auth.uid()));
-- Ticket creation is allowed only through create_support_ticket() RPC.
drop policy if exists "tickets create own" on public.support_tickets;
revoke insert on public.support_tickets from public, anon, authenticated;
drop policy if exists "tickets update staff only" on public.support_tickets;
create policy "tickets update staff only" on public.support_tickets for update to authenticated
using (public.is_staff(auth.uid())) with check (public.is_staff(auth.uid()));

drop policy if exists "messages read ticket participant or staff" on public.support_messages;
create policy "messages read ticket participant or staff" on public.support_messages for select to authenticated
using (exists (select 1 from public.support_tickets t where t.id = ticket_id and (t.user_id = auth.uid() or public.is_staff(auth.uid()))));
-- Messages can be inserted only through send_support_message() RPC.
drop policy if exists "messages send as self on own ticket" on public.support_messages;
revoke insert on public.support_messages from public, anon, authenticated;

-- Bootstrap the sole owner manually after creating/logging into the first account:
-- select id, email from auth.users where email = 'YOUR_OWNER_EMAIL';
-- insert into public.user_roles (user_id, role) values ('REPLACE_WITH_AUTH_USER_UUID', 'owner');

-- Safe migration for projects where profiles was created before cloud profile fields.
alter table public.profiles add column if not exists bio text not null default '';
alter table public.profiles add column if not exists telegram text not null default '';


-- Support access grants: RLS policies above remain the row-level security boundary.
grant select on public.support_tickets to authenticated;
grant update on public.support_tickets to authenticated;
grant select on public.support_messages to authenticated;

-- Versioned legal-consent records. No client-side update/delete is permitted.
create table if not exists public.legal_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  document_type text not null check (document_type in ('terms','privacy','personal_data','marketing')),
  document_version text not null,
  accepted_at timestamptz not null default now(),
  unique (user_id, document_type, document_version)
);
alter table public.legal_consents enable row level security;
drop policy if exists "users read own legal consents" on public.legal_consents;
create policy "users read own legal consents" on public.legal_consents
for select to authenticated using (user_id = auth.uid());
drop policy if exists "users insert own legal consents" on public.legal_consents;
create policy "users insert own legal consents" on public.legal_consents
for insert to authenticated with check (user_id = auth.uid());
grant select, insert on public.legal_consents to authenticated;


-- ===== Integrated V10 schema component: 202612220001_support_hardening.sql =====
-- CRYPTEX AI V9 support hardening migration
-- Apply to the production Supabase project before shipping the updated support UI.
-- Functions use auth.uid() and enforce participant/staff permissions server-side.

create or replace function public.create_support_ticket(p_subject text, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_ticket uuid;
begin
  if v_user is null then raise exception 'Authentication required' using errcode = '28000'; end if;
  if p_subject is null or char_length(btrim(p_subject)) < 3 or char_length(btrim(p_subject)) > 160 then
    raise exception 'Subject must be 3-160 characters' using errcode = '22023';
  end if;
  if p_body is null or char_length(btrim(p_body)) < 1 or char_length(p_body) > 5000 then
    raise exception 'Message must be 1-5000 characters' using errcode = '22023';
  end if;

  insert into public.support_tickets(user_id, subject)
  values (v_user, btrim(p_subject))
  returning id into v_ticket;

  insert into public.support_messages(ticket_id, sender_id, body)
  values (v_ticket, v_user, btrim(p_body));

  return v_ticket;
end;
$$;

create or replace function public.send_support_message(p_ticket_id uuid, p_body text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_owner uuid;
  v_staff boolean;
begin
  if v_user is null then raise exception 'Authentication required' using errcode = '28000'; end if;
  if p_body is null or char_length(btrim(p_body)) < 1 or char_length(p_body) > 5000 then
    raise exception 'Message must be 1-5000 characters' using errcode = '22023';
  end if;

  select user_id into v_owner from public.support_tickets where id = p_ticket_id for update;
  if not found then raise exception 'Ticket not found' using errcode = 'P0002'; end if;

  select public.is_staff(v_user) into v_staff;
  if v_owner <> v_user and not coalesce(v_staff,false) then
    raise exception 'Not allowed' using errcode = '42501';
  end if;

  if exists(select 1 from public.support_tickets where id=p_ticket_id and status='closed') then
    raise exception 'Ticket is closed' using errcode = '55000';
  end if;

  insert into public.support_messages(ticket_id, sender_id, body)
  values (p_ticket_id, v_user, btrim(p_body));

  if coalesce(v_staff,false) then
    update public.support_tickets set status='answered' where id=p_ticket_id;
  else
    update public.support_tickets set status='open' where id=p_ticket_id;
  end if;
end;
$$;

revoke all on function public.create_support_ticket(text,text) from public, anon;
revoke all on function public.send_support_message(uuid,text) from public, anon;
grant execute on function public.create_support_ticket(text,text) to authenticated;
grant execute on function public.send_support_message(uuid,text) to authenticated;

-- Prevent direct table writes from bypassing the transactional RPC validation.
-- SECURITY DEFINER RPCs above perform these inserts using the function owner's privileges.
drop policy if exists "tickets create own" on public.support_tickets;
drop policy if exists "messages send as self on own ticket" on public.support_messages;
revoke insert on public.support_tickets from public, anon, authenticated;
revoke insert on public.support_messages from public, anon, authenticated;

-- Referral attribution is preview-only; clients must not self-assign referrers or rewards.
drop policy if exists "referrals insert own referral" on public.referrals;
revoke insert on public.referrals from public, anon, authenticated;


-- ===== Integrated V10 schema component: 202612230001_ai_academy_notifications.sql =====
-- CRYPTEX AI V9: announcements and per-user notification inbox.
create table if not exists public.app_announcements (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('release','new_coin','market','academy','general')),
  title text not null check (char_length(title) between 3 and 160),
  body text not null check (char_length(body) between 1 and 2000),
  target_page text not null default 'home',
  published boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists app_announcements_published_idx
  on public.app_announcements(published_at desc) where published = true;
alter table public.app_announcements enable row level security;
drop policy if exists "users read published announcements" on public.app_announcements;
create policy "users read published announcements" on public.app_announcements
  for select to authenticated using (published = true);

create table if not exists public.user_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  kind text not null check (kind in ('academy','release','new_coin','market','general')),
  title text not null check (char_length(title) between 3 and 160),
  body text not null check (char_length(body) between 1 and 2000),
  target_page text not null default 'notifications',
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists user_notifications_user_created_idx
  on public.user_notifications(user_id, created_at desc);
alter table public.user_notifications enable row level security;
drop policy if exists "users read own notifications" on public.user_notifications;
create policy "users read own notifications" on public.user_notifications
  for select to authenticated using (user_id = auth.uid());
drop policy if exists "users mark own notifications read" on public.user_notifications;
create policy "users mark own notifications read" on public.user_notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
revoke insert, delete on public.user_notifications from public, anon, authenticated;
grant select, update on public.user_notifications to authenticated;
revoke insert, update, delete on public.app_announcements from public, anon, authenticated;
grant select on public.app_announcements to authenticated;

-- Cloud-synced Academy progress. Local progress remains available as an offline fallback.
create table if not exists public.academy_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  completed_lessons integer[] not null default '{}',
  last_lesson integer not null default 0 check (last_lesson between 0 and 9),
  last_activity timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.academy_progress enable row level security;
drop policy if exists "users read own academy progress" on public.academy_progress;
create policy "users read own academy progress" on public.academy_progress
  for select to authenticated using (user_id = auth.uid());
drop policy if exists "users insert own academy progress" on public.academy_progress;
create policy "users insert own academy progress" on public.academy_progress
  for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "users update own academy progress" on public.academy_progress;
create policy "users update own academy progress" on public.academy_progress
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, insert, update on public.academy_progress to authenticated;

-- Basic per-user AI request quota: 20 requests per UTC day.
create table if not exists public.ai_analyst_usage (
  user_id uuid not null references auth.users(id) on delete cascade,
  window_start date not null,
  request_count integer not null default 0 check (request_count between 0 and 20),
  primary key (user_id, window_start)
);
alter table public.ai_analyst_usage enable row level security;
revoke all on public.ai_analyst_usage from public, anon, authenticated;

create or replace function public.consume_ai_analyst_quota()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_count integer;
begin
  if v_user is null then raise exception 'Authentication required' using errcode = '28000'; end if;
  insert into public.ai_analyst_usage(user_id, window_start, request_count)
  values (v_user, (now() at time zone 'UTC')::date, 1)
  on conflict (user_id, window_start)
  do update set request_count = public.ai_analyst_usage.request_count + 1
    where public.ai_analyst_usage.request_count < 20
  returning request_count into v_count;
  return v_count is not null;
end;
$$;
revoke all on function public.consume_ai_analyst_quota() from public, anon;
grant execute on function public.consume_ai_analyst_quota() to authenticated;


-- ===== Integrated V10 schema component: 202612230002_v10_support_read_access.sql =====
-- CRYPTEX AI V10: allow authenticated ticket participants and staff to read support threads.
-- This addresses PostgREST "permission denied for table support_tickets" without opening cross-user access.
-- Apply after 202612220001_support_hardening.sql.

alter table public.support_tickets enable row level security;
alter table public.support_messages enable row level security;

grant select on public.support_tickets to authenticated;
grant select on public.support_messages to authenticated;

drop policy if exists "v10 participants read support tickets" on public.support_tickets;
create policy "v10 participants read support tickets"
on public.support_tickets
for select
to authenticated
using (
  user_id = auth.uid()
  or coalesce(public.is_staff(auth.uid()), false)
);

drop policy if exists "v10 participants read support messages" on public.support_messages;
create policy "v10 participants read support messages"
on public.support_messages
for select
to authenticated
using (
  exists (
    select 1
    from public.support_tickets t
    where t.id = support_messages.ticket_id
      and (
        t.user_id = auth.uid()
        or coalesce(public.is_staff(auth.uid()), false)
      )
  )
);

-- No direct writes are granted here. Ticket/message creation remains restricted
-- to the transactional RPC functions from 202612220001_support_hardening.sql.


-- ===== Integrated V10 schema component: 202612230003_v10_watchlist_sync.sql =====
-- CRYPTEX AI V10: cloud-synced per-user Watchlist.
create table if not exists public.user_watchlist_items (
  user_id uuid not null references auth.users(id) on delete cascade,
  symbol text not null check (symbol ~ '^[A-Z0-9]{2,20}$'),
  created_at timestamptz not null default now(),
  primary key (user_id, symbol)
);
alter table public.user_watchlist_items enable row level security;

drop policy if exists "v10 users read own watchlist" on public.user_watchlist_items;
create policy "v10 users read own watchlist"
on public.user_watchlist_items
for select to authenticated
using (user_id = auth.uid());

revoke all on public.user_watchlist_items from public, anon, authenticated;
grant select on public.user_watchlist_items to authenticated;

create or replace function public.replace_user_watchlist(p_symbols text[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if coalesce(cardinality(p_symbols), 0) > 100 then
    raise exception 'Watchlist limit is 100 symbols' using errcode = '22023';
  end if;
  if exists (
    select 1
    from unnest(coalesce(p_symbols, array[]::text[])) as item(symbol)
    where symbol is null or upper(btrim(symbol)) !~ '^[A-Z0-9]{2,20}$'
  ) then
    raise exception 'Invalid symbol in Watchlist' using errcode = '22023';
  end if;

  delete from public.user_watchlist_items where user_id = v_user;
  insert into public.user_watchlist_items(user_id, symbol)
  select v_user, distinct_symbol
  from (
    select distinct upper(btrim(symbol)) as distinct_symbol
    from unnest(coalesce(p_symbols, array[]::text[])) as item(symbol)
  ) normalized;
end;
$$;

revoke all on function public.replace_user_watchlist(text[]) from public, anon;
grant execute on function public.replace_user_watchlist(text[]) to authenticated;


-- ===== Integrated V10 schema component: 202612230004_v10_function_privileges.sql =====
-- CRYPTEX AI V10 security hardening.
-- Helper functions are SECURITY DEFINER and must not be callable anonymously.

-- Ignore caller-supplied user IDs: role checks are always scoped to the JWT user.
create or replace function public.has_role(target_user uuid, required_role text)
returns boolean language sql stable security definer
set search_path = '' as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role = required_role
  );
$$;

create or replace function public.is_staff(target_user uuid)
returns boolean language sql stable security definer
set search_path = '' as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role in ('owner','admin','support')
  );
$$;

revoke all on function public.has_role(uuid, text) from public, anon;
revoke all on function public.is_staff(uuid) from public, anon;
grant execute on function public.has_role(uuid, text) to authenticated;
grant execute on function public.is_staff(uuid) to authenticated;

-- Authenticated users may only mark their own notification as read, not rewrite content.
revoke update on table public.user_notifications from public, anon, authenticated;
grant update (read_at) on table public.user_notifications to authenticated;


-- ===== Integrated V10 schema component: 202612230005_v10_rls_performance_and_trigger_privileges.sql =====
-- CRYPTEX AI V10: remove redundant RLS work and restrict trigger-only functions.
-- Keep row ownership and staff visibility semantics unchanged.

-- Trigger-only function: triggers continue to execute it, API roles cannot invoke it directly.
revoke all on function public.handle_new_user() from public, anon, authenticated;

drop policy if exists "users insert own academy progress" on public.academy_progress;
create policy "users insert own academy progress" on public.academy_progress
for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists "users read own academy progress" on public.academy_progress;
create policy "users read own academy progress" on public.academy_progress
for select to authenticated using (user_id = (select auth.uid()));
drop policy if exists "users update own academy progress" on public.academy_progress;
create policy "users update own academy progress" on public.academy_progress
for update to authenticated using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

drop policy if exists "users insert own legal consents" on public.legal_consents;
create policy "users insert own legal consents" on public.legal_consents
for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists "users read own legal consents" on public.legal_consents;
create policy "users read own legal consents" on public.legal_consents
for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "profiles read own or staff" on public.profiles;
create policy "profiles read own or staff" on public.profiles
for select to authenticated using (
  id = (select auth.uid()) or (select public.is_staff((select auth.uid())))
);
drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own" on public.profiles
for update to authenticated using (id = (select auth.uid()))
with check (id = (select auth.uid()));

drop policy if exists "referrals read participant or staff" on public.referrals;
create policy "referrals read participant or staff" on public.referrals
for select to authenticated using (
  referrer_id = (select auth.uid())
  or referred_user_id = (select auth.uid())
  or (select public.is_staff((select auth.uid())))
);

-- Remove duplicate legacy SELECT policies; keep one optimized policy per action.
drop policy if exists "messages read ticket participant or staff" on public.support_messages;
drop policy if exists "v10 participants read support messages" on public.support_messages;
create policy "v10 participants read support messages" on public.support_messages
for select to authenticated using (
  exists (
    select 1 from public.support_tickets t
    where t.id = support_messages.ticket_id
      and (
        t.user_id = (select auth.uid())
        or (select public.is_staff((select auth.uid())))
      )
  )
);

drop policy if exists "tickets read owner or staff" on public.support_tickets;
drop policy if exists "v10 participants read support tickets" on public.support_tickets;
create policy "v10 participants read support tickets" on public.support_tickets
for select to authenticated using (
  user_id = (select auth.uid())
  or (select public.is_staff((select auth.uid())))
);
drop policy if exists "tickets update staff only" on public.support_tickets;
create policy "tickets update staff only" on public.support_tickets
for update to authenticated
using ((select public.is_staff((select auth.uid()))))
with check ((select public.is_staff((select auth.uid()))));

drop policy if exists "users mark own notifications read" on public.user_notifications;
create policy "users mark own notifications read" on public.user_notifications
for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
drop policy if exists "users read own notifications" on public.user_notifications;
create policy "users read own notifications" on public.user_notifications
for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "roles read own or owner" on public.user_roles;
create policy "roles read own or owner" on public.user_roles
for select to authenticated using (
  user_id = (select auth.uid())
  or (select public.has_role((select auth.uid()), 'owner'))
);

drop policy if exists "v10 users read own watchlist" on public.user_watchlist_items;
create policy "v10 users read own watchlist" on public.user_watchlist_items
for select to authenticated using (user_id = (select auth.uid()));


-- ===== Integrated V10 schema component: 202612230006_v10_foreign_key_indexes.sql =====
-- Cover foreign keys used for joins and cascaded deletes.
create index if not exists profiles_referred_by_idx on public.profiles(referred_by);
create index if not exists referrals_referrer_id_idx on public.referrals(referrer_id);
create index if not exists support_messages_sender_id_idx on public.support_messages(sender_id);
create index if not exists support_messages_ticket_id_idx on public.support_messages(ticket_id);
create index if not exists support_tickets_user_id_idx on public.support_tickets(user_id);
create index if not exists user_roles_granted_by_idx on public.user_roles(granted_by);


-- ===== Integrated V10 schema component: 202612230008_v10_explicit_ai_quota_deny_policy.sql =====
-- AI quota rows are modified only by the authenticated SECURITY DEFINER quota RPC.
-- Explicitly deny direct API access to the underlying usage table.
drop policy if exists "deny direct access to AI quota" on public.ai_analyst_usage;
create policy "deny direct access to AI quota"
on public.ai_analyst_usage
for all
to anon, authenticated
using (false)
with check (false);
