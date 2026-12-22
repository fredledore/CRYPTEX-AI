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
