-- AI quota rows are modified only by the authenticated SECURITY DEFINER quota RPC.
-- Explicitly deny direct API access to the underlying usage table.
drop policy if exists "deny direct access to AI quota" on public.ai_analyst_usage;
create policy "deny direct access to AI quota"
on public.ai_analyst_usage
for all
to anon, authenticated
using (false)
with check (false);
