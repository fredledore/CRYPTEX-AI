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
