-- =====================================================================
--  Attendance App — Supabase schema, RLS, triggers, seed
--  Paste into: Supabase Dashboard -> SQL Editor -> New query -> Run
-- =====================================================================

-- ---------- Extensions ----------
create extension if not exists "uuid-ossp";

-- =====================================================================
--  TABLES
-- =====================================================================

-- profiles: one row per auth user, holds role + org metadata
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null default '',
  email       text not null,
  role        text not null default 'employee' check (role in ('employee','admin')),
  department  text,
  created_at  timestamptz not null default now()
);

-- attendance_logs: one row per check-in (check_out filled on checkout)
create table if not exists public.attendance_logs (
  id          uuid primary key default uuid_generate_v4(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  check_in    timestamptz not null default now(),
  check_out   timestamptz,
  status      text not null check (status in ('on_time','late')),
  late_reason text,
  created_at  timestamptz not null default now()
);

-- leave_requests: annual / sick / wfh requests with admin workflow
create table if not exists public.leave_requests (
  id          uuid primary key default uuid_generate_v4(),
  user_id     uuid not null references public.profiles(id) on delete cascade,
  type        text not null check (type in ('annual','sick','wfh')),
  start_date  date not null,
  end_date    date not null,
  notes       text,
  status      text not null default 'pending' check (status in ('pending','approved','rejected')),
  admin_note  text,
  created_at  timestamptz not null default now()
);

create index if not exists idx_attendance_user   on public.attendance_logs(user_id);
create index if not exists idx_attendance_checkin on public.attendance_logs(check_in);
create index if not exists idx_leave_user         on public.leave_requests(user_id);
create index if not exists idx_leave_status       on public.leave_requests(status);

-- =====================================================================
--  HELPER: is the current user an admin?  (SECURITY DEFINER avoids
--  recursive RLS lookups on the profiles table)
-- =====================================================================
create or replace function public.is_admin()
returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- =====================================================================
--  TRIGGER: auto-create a profile row when a new auth user signs up
-- =====================================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name, role, department)
  values (
    new.id,
    -- Anonymous (guest) users have no email; synthesize one so the NOT NULL
    -- constraint is satisfied.
    coalesce(new.email, 'guest-' || new.id || '@guest.local'),
    coalesce(nullif(new.raw_user_meta_data->>'full_name', ''), 'Guest User'),
    coalesce(new.raw_user_meta_data->>'role', 'employee'),
    new.raw_user_meta_data->>'department'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =====================================================================
--  ROW LEVEL SECURITY
--  Employees: read/write only their own rows.
--  Admins: read/write all rows.
-- =====================================================================

alter table public.profiles        enable row level security;
alter table public.attendance_logs enable row level security;
alter table public.leave_requests  enable row level security;

-- ---------- profiles ----------
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
  for select using (id = auth.uid() or public.is_admin());

drop policy if exists profiles_update on public.profiles;
create policy profiles_update on public.profiles
  for update using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles
  for insert with check (id = auth.uid() or public.is_admin());

-- ---------- attendance_logs ----------
drop policy if exists attendance_select on public.attendance_logs;
create policy attendance_select on public.attendance_logs
  for select using (user_id = auth.uid() or public.is_admin());

drop policy if exists attendance_insert on public.attendance_logs;
create policy attendance_insert on public.attendance_logs
  for insert with check (user_id = auth.uid() or public.is_admin());

drop policy if exists attendance_update on public.attendance_logs;
create policy attendance_update on public.attendance_logs
  for update using (user_id = auth.uid() or public.is_admin())
  with check (user_id = auth.uid() or public.is_admin());

-- ---------- leave_requests ----------
drop policy if exists leave_select on public.leave_requests;
create policy leave_select on public.leave_requests
  for select using (user_id = auth.uid() or public.is_admin());

drop policy if exists leave_insert on public.leave_requests;
create policy leave_insert on public.leave_requests
  for insert with check (user_id = auth.uid() or public.is_admin());

-- Employees may update their own PENDING request; admins update any.
drop policy if exists leave_update on public.leave_requests;
create policy leave_update on public.leave_requests
  for update using (
    public.is_admin() or (user_id = auth.uid() and status = 'pending')
  )
  with check (user_id = auth.uid() or public.is_admin());

-- =====================================================================
--  REALTIME: expose tables to the realtime publication
-- =====================================================================
alter publication supabase_realtime add table public.attendance_logs;
alter publication supabase_realtime add table public.leave_requests;
alter publication supabase_realtime add table public.profiles;

-- =====================================================================
--  SEED DATA  (optional — run after creating the auth users below)
--  ------------------------------------------------------------------
--  1) Create users in Authentication -> Users (or via app sign-up):
--       admin@demo.com    / Passw0rd!   (set role admin, see below)
--       sokha@demo.com    / Passw0rd!
--       dara@demo.com     / Passw0rd!
--  2) Promote the admin (replace email if different):
--       update public.profiles set role='admin', department='Management',
--         full_name='Admin User' where email='admin@demo.com';
--  3) Set names/departments for employees as desired:
--       update public.profiles set full_name='Sokha Pich', department='Engineering'
--         where email='sokha@demo.com';
--       update public.profiles set full_name='Dara Chan',  department='Design'
--         where email='dara@demo.com';
--
--  Sample attendance/leave rows (run after the users exist):
--    with u as (select id from public.profiles where email='sokha@demo.com')
--    insert into public.attendance_logs (user_id, check_in, check_out, status)
--    select id, now() - interval '1 day' + time '08:45',
--               now() - interval '1 day' + time '17:30', 'on_time' from u;
-- =====================================================================
