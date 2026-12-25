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
