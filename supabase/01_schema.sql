-- ============================================================================
-- GymFlow - 01_schema.sql
-- Skema tabel, relasi, constraint, index, dan trigger dasar.
-- Jalankan pertama kali di Supabase SQL Editor.
-- ============================================================================

create extension if not exists pgcrypto;

-- 1. Tabel admins (terhubung ke Supabase Auth)
create table if not exists public.admins (
  id uuid primary key default gen_random_uuid(),
  auth_user_id uuid unique not null references auth.users(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now()
);

-- 2. Sequence dan tabel members
create sequence if not exists public.member_code_seq start 1;

create table if not exists public.members (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  name text not null,
  whatsapp text not null,
  gender text not null check (gender in ('Laki-laki', 'Perempuan')),
  address text,
  qr_token text unique not null default replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
  qr_active boolean not null default true,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create or replace function public.generate_member_code()
returns trigger
language plpgsql
as $$
begin
  if new.code is null or btrim(new.code) = '' then
    new.code := 'GF-' || lpad(nextval('public.member_code_seq')::text, 4, '0');
  end if;
  if new.qr_token is null or btrim(new.qr_token) = '' then
    new.qr_token := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  end if;
  return new;
end;
$$;

drop trigger if exists trg_generate_member_code on public.members;
create trigger trg_generate_member_code
before insert on public.members
for each row
execute function public.generate_member_code();

-- 3. Tabel membership_plans
create table if not exists public.membership_plans (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  duration_days int not null check (duration_days > 0),
  price int not null check (price >= 0),
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 4. Tabel memberships
create table if not exists public.memberships (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  plan_id uuid not null references public.membership_plans(id) on delete restrict,
  start_date date,
  end_date date,
  status text not null default 'pending_payment'
    check (status in ('pending_payment', 'active', 'expired', 'cancelled')),
  created_at timestamptz not null default now()
);

-- 5. Tabel payments (Tunai & Midtrans Sandbox)
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  membership_id uuid not null references public.memberships(id) on delete restrict,
  amount int not null check (amount >= 0),
  method text not null check (method in ('cash', 'midtrans')),
  status text not null default 'pending'
    check (status in ('pending', 'paid', 'rejected', 'cancelled')),
  reference text,
  order_id text unique,
  payment_url text,
  midtrans_transaction_id text,
  payment_type text,
  reject_reason text,
  verified_at timestamptz,
  verified_by uuid references public.admins(id) on delete set null,
  created_at timestamptz not null default now()
);

-- 6. Tabel trainers
create table if not exists public.trainers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  whatsapp text not null,
  specialization text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- 7. Tabel check_ins
create table if not exists public.check_ins (
  id uuid primary key default gen_random_uuid(),
  member_id uuid references public.members(id) on delete set null,
  checked_in_at timestamptz not null default now(),
  method text not null default 'qr' check (method in ('qr', 'manual')),
  result text not null check (result in ('success', 'rejected')),
  reason text,
  admin_id uuid references public.admins(id) on delete set null,
  created_at timestamptz not null default now()
);

-- 8. Tabel trainer_bookings
create table if not exists public.trainer_bookings (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete restrict,
  trainer_id uuid not null references public.trainers(id) on delete restrict,
  booking_date date not null,
  start_time time not null,
  end_time time not null,
  notes text,
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected', 'completed', 'cancelled')),
  created_at timestamptz not null default now(),
  constraint chk_booking_time_range check (end_time > start_time)
);

-- Cegah bentrok jadwal booking trainer untuk status pending / approved (PRD 5.10)
create or replace function public.prevent_overlapping_trainer_booking()
returns trigger
language plpgsql
as $$
begin
  if new.status in ('pending', 'approved') then
    if exists (
      select 1
      from public.trainer_bookings tb
      where tb.trainer_id = new.trainer_id
        and tb.booking_date = new.booking_date
        and tb.id <> coalesce(new.id, '00000000-0000-0000-0000-000000000000'::uuid)
        and tb.status in ('pending', 'approved')
        and new.start_time < tb.end_time
        and new.end_time > tb.start_time
    ) then
      raise exception 'Jadwal trainer bertumpang tindih dengan booking lain yang masih pending atau approved';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_overlapping_trainer_booking on public.trainer_bookings;
create trigger trg_prevent_overlapping_trainer_booking
before insert or update on public.trainer_bookings
for each row
execute function public.prevent_overlapping_trainer_booking();

-- 9. Tabel notifications (log pesan WhatsApp yang disiapkan)
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members(id) on delete cascade,
  type text not null,
  message text not null,
  created_at timestamptz not null default now()
);

-- Index untuk performa query
create index if not exists idx_members_code on public.members(code);
create index if not exists idx_members_qr_token on public.members(qr_token);
create index if not exists idx_memberships_member_status on public.memberships(member_id, status);
create index if not exists idx_payments_membership_status on public.payments(membership_id, status);
create index if not exists idx_payments_order_id on public.payments(order_id);
create index if not exists idx_check_ins_member_date on public.check_ins(member_id, checked_in_at desc);
create index if not exists idx_trainer_bookings_trainer_date on public.trainer_bookings(trainer_id, booking_date);
