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
