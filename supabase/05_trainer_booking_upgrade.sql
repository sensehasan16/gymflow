-- ============================================================================
-- GymFlow - 05_trainer_booking_upgrade.sql
-- Migrasi upgrade fitur Trainer & Booking Trainer:
-- 1. Tambah harga per sesi pada trainers (session_price > 0)
-- 2. Tambah multi-tanggal booking (trainer_booking_dates)
-- 3. Tambah harga salinan, total, & status bayar tunai pada trainer_bookings
-- 4. RPC create_trainer_booking & mark_trainer_booking_paid dalam 1 transaksi
-- Aman untuk data booking lama. Jalankan di Supabase SQL Editor.
-- ============================================================================

-- 1. Tambah kolom harga per sesi pada tabel trainers
alter table public.trainers
  add column if not exists session_price int not null default 100000;

alter table public.trainers
  drop constraint if exists chk_trainers_session_price_positive;
alter table public.trainers
  add constraint chk_trainers_session_price_positive check (session_price > 0);

-- 2. Tambah kolom harga & pembayaran tunai pada tabel trainer_bookings
-- (total_amount dan session_price dibiarkan nullable untuk data booking lama)
alter table public.trainer_bookings
  add column if not exists session_price int,
  add column if not exists total_amount int,
  add column if not exists payment_status text not null default 'unpaid',
  add column if not exists paid_at timestamptz,
  add column if not exists paid_by uuid references public.admins(id) on delete set null;

alter table public.trainer_bookings
  drop constraint if exists chk_trainer_bookings_payment_status;
alter table public.trainer_bookings
  add constraint chk_trainer_bookings_payment_status
  check (payment_status in ('unpaid', 'paid'));

-- 3. Tabel anak untuk menyimpan banyak tanggal dalam satu booking
create table if not exists public.trainer_booking_dates (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.trainer_bookings(id) on delete cascade,
  trainer_id uuid not null references public.trainers(id) on delete restrict,
  booking_date date not null,
  start_time time not null,
  end_time time not null,
  created_at timestamptz not null default now(),
  constraint uq_booking_date_per_booking unique (booking_id, booking_date),
  constraint chk_booking_dates_time_range check (end_time > start_time)
);

create index if not exists idx_trainer_booking_dates_lookup
  on public.trainer_booking_dates(trainer_id, booking_date);

-- Salin data booking lama ke tabel trainer_booking_dates agar tetap aman & tampil
insert into public.trainer_booking_dates (
  booking_id,
  trainer_id,
  booking_date,
  start_time,
  end_time
)
select
  tb.id,
  tb.trainer_id,
  tb.booking_date,
  tb.start_time,
  tb.end_time
from public.trainer_bookings tb
where tb.booking_date is not null
on conflict (booking_id, booking_date) do nothing;

-- 4. RLS & hak akses untuk trainer_booking_dates (hanya admin)
grant select, insert, update, delete on public.trainer_booking_dates to authenticated;

alter table public.trainer_booking_dates enable row level security;

drop policy if exists "trainer_booking_dates_admin_all" on public.trainer_booking_dates;
create policy "trainer_booking_dates_admin_all"
  on public.trainer_booking_dates for all
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- 5. Cegah pembatalan/penolakan booking yang sudah Lunas (belum ada fitur refund)
create or replace function public.guard_paid_trainer_booking()
returns trigger
language plpgsql
as $$
begin
  if old.payment_status = 'paid' and new.status in ('cancelled', 'rejected') then
    raise exception 'Booking yang sudah Lunas tidak dapat dibatalkan atau ditolak';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_paid_trainer_booking on public.trainer_bookings;
create trigger trg_guard_paid_trainer_booking
before update on public.trainer_bookings
for each row
execute function public.guard_paid_trainer_booking();

-- 6. RPC Buat Booking Trainer Multi-Tanggal dalam satu transaksi database
create or replace function public.create_trainer_booking(
  p_member_id uuid,
  p_trainer_id uuid,
  p_dates date[],
  p_start_time time,
  p_end_time time,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin_id uuid;
  v_trainer record;
  v_member record;
  v_today_wib date;
  v_unique_dates date[];
  v_date date;
  v_conflict_dates text[];
  v_booking_id uuid;
  v_total_amount int;
begin
  select id into v_admin_id
  from public.admins
  where auth_user_id = auth.uid();

  if v_admin_id is null then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  if p_dates is null or coalesce(array_length(p_dates, 1), 0) = 0 then
    raise exception 'Pilih minimal satu tanggal booking';
  end if;

  if p_end_time <= p_start_time then
    raise exception 'Jam selesai harus lebih besar dari jam mulai';
  end if;

  -- Buang tanggal ganda dan urutkan secara ascending
  select array_agg(distinct d order by d)
  into v_unique_dates
  from unnest(p_dates) as d
  where d is not null;

  if v_unique_dates is null or array_length(v_unique_dates, 1) = 0 then
    raise exception 'Pilih minimal satu tanggal booking yang valid';
  end if;

  v_today_wib := (now() at time zone 'Asia/Jakarta')::date;

  foreach v_date in array v_unique_dates loop
    if v_date < v_today_wib then
      raise exception 'Tanggal booking tidak boleh tanggal lampau (%)', to_char(v_date, 'DD Mon YYYY');
    end if;
  end loop;

  select id, is_active
  into v_member
  from public.members
  where id = p_member_id;

  if not found or not v_member.is_active then
    raise exception 'Member tidak ditemukan atau sedang nonaktif';
  end if;

  select id, session_price, is_active
  into v_trainer
  from public.trainers
  where id = p_trainer_id;

  if not found or not v_trainer.is_active then
    raise exception 'Trainer tidak ditemukan atau sedang nonaktif';
  end if;

  if v_trainer.session_price is null or v_trainer.session_price <= 0 then
    raise exception 'Harga per sesi trainer tidak valid';
  end if;

  -- Cek bentrok per tanggal untuk status pending / approved
  select array_agg(distinct to_char(tbd.booking_date, 'DD Mon YYYY') order by to_char(tbd.booking_date, 'DD Mon YYYY'))
  into v_conflict_dates
  from public.trainer_booking_dates tbd
  join public.trainer_bookings tb on tb.id = tbd.booking_id
  where tbd.trainer_id = p_trainer_id
    and tb.status in ('pending', 'approved')
    and tbd.booking_date = any(v_unique_dates)
    and p_start_time < tbd.end_time
    and p_end_time > tbd.start_time;

  if v_conflict_dates is not null and array_length(v_conflict_dates, 1) > 0 then
    raise exception 'Jadwal trainer bentrok pada tanggal: %', array_to_string(v_conflict_dates, ', ');
  end if;

  -- Total dihitung ulang di database (jangan percaya input aplikasi)
  v_total_amount := v_trainer.session_price * array_length(v_unique_dates, 1);

  -- Nonaktifkan sementara trigger lama agar insert multi-tanggal dikontrol penuh oleh RPC ini
  insert into public.trainer_bookings (
    member_id,
    trainer_id,
    booking_date,
    start_time,
    end_time,
    notes,
    status,
    session_price,
    total_amount,
    payment_status
  )
  values (
    p_member_id,
    p_trainer_id,
    v_unique_dates[1],
    p_start_time,
    p_end_time,
    case when p_notes is null or btrim(p_notes) = '' then null else btrim(p_notes) end,
    'pending',
    v_trainer.session_price,
    v_total_amount,
    'unpaid'
  )
  returning id into v_booking_id;

  insert into public.trainer_booking_dates (
    booking_id,
    trainer_id,
    booking_date,
    start_time,
    end_time
  )
  select
    v_booking_id,
    p_trainer_id,
    d,
    p_start_time,
    p_end_time
  from unnest(v_unique_dates) as d;

  return jsonb_build_object(
    'booking_id', v_booking_id,
    'session_price', v_trainer.session_price,
    'total_days', array_length(v_unique_dates, 1),
    'total_amount', v_total_amount
  );
end;
$$;

-- 7. RPC Tandai Lunas Pembayaran Tunai Booking Trainer
create or replace function public.mark_trainer_booking_paid(p_booking_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin_id uuid;
  v_booking record;
begin
  select id into v_admin_id
  from public.admins
  where auth_user_id = auth.uid();

  if v_admin_id is null then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  select id, status, payment_status, total_amount
  into v_booking
  from public.trainer_bookings
  where id = p_booking_id
  for update;

  if not found then
    raise exception 'Booking tidak ditemukan';
  end if;

  if v_booking.status in ('cancelled', 'rejected') then
    raise exception 'Booking berstatus % tidak dapat ditandai lunas', v_booking.status;
  end if;

  if v_booking.payment_status = 'paid' then
    raise exception 'Booking ini sudah berstatus Lunas';
  end if;

  if coalesce(v_booking.total_amount, 0) <= 0 then
    raise exception 'Total biaya booking belum tersedia';
  end if;

  update public.trainer_bookings
  set payment_status = 'paid',
      paid_at = now(),
      paid_by = v_admin_id
  where id = p_booking_id;

  return jsonb_build_object(
    'booking_id', p_booking_id,
    'payment_status', 'paid',
    'paid_at', now()
  );
end;
$$;

grant execute on function public.create_trainer_booking(uuid, uuid, date[], time, time, text) to authenticated;
grant execute on function public.mark_trainer_booking_paid(uuid) to authenticated;
