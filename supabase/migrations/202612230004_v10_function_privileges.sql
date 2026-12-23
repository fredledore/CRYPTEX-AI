-- CRYPTEX AI V10 security hardening.
-- Helper functions are SECURITY DEFINER and must not be callable anonymously.

revoke all on function public.has_role(uuid, text) from public, anon;
revoke all on function public.is_staff(uuid) from public, anon;
grant execute on function public.has_role(uuid, text) to authenticated;
grant execute on function public.is_staff(uuid, text) to authenticated;
