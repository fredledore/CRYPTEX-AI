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
    where user_id = target_user and role = required_role
  );
$$;

create or replace function public.is_staff(target_user uuid)
returns boolean language sql stable security definer
set search_path = '' as $$
  select exists (
    select 1 from public.user_roles
    where user_id = target_user and role in ('owner','admin','support')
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
