-- Cover foreign keys used for joins and cascaded deletes.
create index if not exists profiles_referred_by_idx on public.profiles(referred_by);
create index if not exists referrals_referrer_id_idx on public.referrals(referrer_id);
create index if not exists support_messages_sender_id_idx on public.support_messages(sender_id);
create index if not exists support_messages_ticket_id_idx on public.support_messages(ticket_id);
create index if not exists support_tickets_user_id_idx on public.support_tickets(user_id);
create index if not exists user_roles_granted_by_idx on public.user_roles(granted_by);
