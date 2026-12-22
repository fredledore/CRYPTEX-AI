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
