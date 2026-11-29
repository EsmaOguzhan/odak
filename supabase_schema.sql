-- Odak: Supabase şeması. Supabase > SQL Editor'a yapıştırıp çalıştır.
-- category: 'ders','proje','yazi','okuma','serbest'

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  daily_goal_hours int not null default 4 check (daily_goal_hours in (2,4,6,8)),
  settings jsonb not null default '{}'::jsonb,
  calendar_token uuid not null default gen_random_uuid() unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.focus_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  started_at timestamptz not null,
  ended_at timestamptz not null,
  duration_minutes numeric(8,2) not null,
  mode text not null check (mode in ('odak','mola')),
  category text check (category in ('ders','proje','yazi','okuma','serbest')),
  frequency_used text,
  created_at timestamptz not null default now(),
  unique (user_id, ended_at)
);
create index on public.focus_sessions (user_id, started_at desc);

create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  session_id uuid references public.focus_sessions(id) on delete cascade,
  entry_date date not null default current_date,
  title text,
  content text,
  mood smallint check (mood between 1 and 5),
  tags text[] not null default '{}',
  created_at timestamptz not null default now()
);
create index on public.journal_entries (user_id, entry_date desc);
create index on public.journal_entries using gin (tags);

alter table public.profiles enable row level security;
alter table public.focus_sessions enable row level security;
alter table public.journal_entries enable row level security;

create policy "profiles: own" on public.profiles for all using (id = auth.uid()) with check (id = auth.uid());
create policy "sessions: own" on public.focus_sessions for all using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "journal: own" on public.journal_entries for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Ortak görünüm: yalnızca toplam dakikalar (seans ve günlük kayıtları özel kalır)
create view public.team_totals as
select p.id, p.display_name,
  coalesce(sum(s.duration_minutes), 0) as total_minutes,
  coalesce(sum(s.duration_minutes) filter (where s.ended_at >= (date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul')), 0) as today_minutes,
  coalesce(sum(s.duration_minutes) filter (where s.ended_at >= now() - interval '7 days'), 0) as week_minutes
from public.profiles p
left join public.focus_sessions s on s.user_id = p.id and s.mode = 'odak'
group by p.id, p.display_name;
grant select on public.team_totals to authenticated;
