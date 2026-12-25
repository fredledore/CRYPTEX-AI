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
