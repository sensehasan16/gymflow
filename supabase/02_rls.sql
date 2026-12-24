-- ============================================================================
-- GymFlow - 02_rls.sql
-- Row Level Security (RLS) untuk seluruh tabel & bucket storage.
-- Hanya user yang terdaftar di tabel public.admins yang dapat mengakses data.
-- Jalankan setelah 01_schema.sql.
-- ============================================================================

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admins a
    where a.auth_user_id = auth.uid()
  );
$$;

-- Hak akses dasar role authenticated pada schema public (keamanan tetap dijaga oleh RLS)
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on all functions in schema public to authenticated;

alter default privileges in schema public
  grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public
  grant usage, select on sequences to authenticated;

-- Aktifkan RLS di semua tabel
alter table public.admins enable row level security;
alter table public.members enable row level security;
alter table public.membership_plans enable row level security;
alter table public.memberships enable row level security;
alter table public.payments enable row level security;
alter table public.trainers enable row level security;
alter table public.check_ins enable row level security;
alter table public.trainer_bookings enable row level security;
alter table public.notifications enable row level security;

-- Policy tabel admins
drop policy if exists "admins_select_admin" on public.admins;
create policy "admins_select_admin"
  on public.admins for select
  to authenticated
  using (public.is_admin());

drop policy if exists "admins_update_self" on public.admins;
create policy "admins_update_self"
  on public.admins for update
  to authenticated
  using (auth_user_id = auth.uid() and public.is_admin())
  with check (auth_user_id = auth.uid() and public.is_admin());

-- Policy tabel operasional (hanya admin terautentikasi)
drop policy if exists "members_admin_all" on public.members;
create policy "members_admin_all"
  on public.members for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "membership_plans_admin_all" on public.membership_plans;
create policy "membership_plans_admin_all"
  on public.membership_plans for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "memberships_admin_all" on public.memberships;
create policy "memberships_admin_all"
  on public.memberships for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "payments_admin_all" on public.payments;
create policy "payments_admin_all"
  on public.payments for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "trainers_admin_all" on public.trainers;
create policy "trainers_admin_all"
  on public.trainers for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "check_ins_admin_all" on public.check_ins;
create policy "check_ins_admin_all"
  on public.check_ins for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "trainer_bookings_admin_all" on public.trainer_bookings;
create policy "trainer_bookings_admin_all"
  on public.trainer_bookings for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "notifications_admin_all" on public.notifications;
create policy "notifications_admin_all"
  on public.notifications for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Policy Storage Bucket (memastikan hanya admin yang dapat mengakses bucket jika ada)
drop policy if exists "storage_objects_admin_all" on storage.objects;
create policy "storage_objects_admin_all"
  on storage.objects for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());
