-- =====================================================================
--  Attendance Pro — v2 upgrade (run AFTER schema.sql)
--  Adds: office/remote mode, break tracking, location on attendance;
--        generalized `requests` table (overtime/correction/remote/annual/sick);
--        profile fields (avatar, position, phone).
--  Safe to re-run (uses IF NOT EXISTS / OR REPLACE).
-- =====================================================================

-- ---------- profiles: extra fields ----------
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists position   text;
alter table public.profiles add column if not exists phone      text;

-- ---------- attendance_logs: mode / location / break ----------
alter table public.attendance_logs
  add column if not exists mode text not null default 'office'
    check (mode in ('office','remote'));
alter table public.attendance_logs add column if not exists location    text;
alter table public.attendance_logs add column if not exists break_start timestamptz;
alter table public.attendance_logs
  add column if not exists break_seconds integer not null default 0;

-- =====================================================================
--  requests: one table for all request types shown in the Hub
-- =====================================================================
create table if not exists public.requests (
  id          uuid primary key default uuid_generate_v4(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  type        text not null check (type in
                ('overtime','correction','remote','annual','sick')),
  title       text,                 -- short label e.g. "2 Hours" / date range
  details     text,                 -- free-text description / notes
  start_date  date,
  end_date    date,
  status      text not null default 'pending'
                check (status in ('pending','approved','rejected')),
  admin_note  text,
  created_at  timestamptz not null default now()
);

create index if not exists idx_requests_user   on public.requests(user_id);
create index if not exists idx_requests_status on public.requests(status);

alter table public.requests enable row level security;

drop policy if exists requests_select on public.requests;
create policy requests_select on public.requests
  for select using (user_id = auth.uid() or public.is_admin());

drop policy if exists requests_insert on public.requests;
create policy requests_insert on public.requests
  for insert with check (user_id = auth.uid() or public.is_admin());

drop policy if exists requests_update on public.requests;
create policy requests_update on public.requests
  for update using (
    public.is_admin() or (user_id = auth.uid() and status = 'pending')
  ) with check (user_id = auth.uid() or public.is_admin());

-- realtime
alter publication supabase_realtime add table public.requests;

-- =====================================================================
--  OPTIONAL: migrate existing leave_requests rows into requests
--  (only if you created leave rows under v1; harmless otherwise)
-- =====================================================================
insert into public.requests (user_id, type, title, details, start_date, end_date, status, admin_note, created_at)
select user_id, type,
       to_char(start_date,'Mon DD') || ' - ' || to_char(end_date,'Mon DD'),
       notes, start_date, end_date, status, admin_note, created_at
from public.leave_requests
on conflict do nothing;

-- =====================================================================
--  AVATARS storage bucket (for Edit Profile → tap-to-change photo)
--  Public read; each user can write only their own <uid>/ folder.
-- =====================================================================
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

drop policy if exists "avatars public read" on storage.objects;
create policy "avatars public read"
  on storage.objects for select
  using (bucket_id = 'avatars');

drop policy if exists "avatars owner write" on storage.objects;
create policy "avatars owner write"
  on storage.objects for insert
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "avatars owner update" on storage.objects;
create policy "avatars owner update"
  on storage.objects for update
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- =====================================================================
--  Personal + employment profile fields (Profile sheets)
-- =====================================================================
alter table public.profiles add column if not exists gender          text;
alter table public.profiles add column if not exists date_of_birth   date;
alter table public.profiles add column if not exists address         text;
alter table public.profiles add column if not exists bio             text;
alter table public.profiles add column if not exists employment_type text;
alter table public.profiles add column if not exists work_location   text;
alter table public.profiles add column if not exists manager         text;
