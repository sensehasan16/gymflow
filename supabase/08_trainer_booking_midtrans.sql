-- ============================================================================
-- GymFlow - 08_trainer_booking_midtrans.sql
-- Menambahkan metode pembayaran Non-tunai (Midtrans Sandbox) pada Booking Trainer
-- di samping metode Tunai yang sudah ada.
-- Aman untuk seluruh data booking lama. Jalankan di Supabase SQL Editor.
-- ============================================================================

-- 1. Tambah kolom metode pembayaran & metadata Midtrans pada trainer_bookings
alter table public.trainer_bookings
  add column if not exists payment_method text not null default 'cash',
  add column if not exists order_id text,
  add column if not exists payment_url text,
  add column if not exists midtrans_transaction_id text,
  add column if not exists payment_type text;

alter table public.trainer_bookings
  drop constraint if exists chk_trainer_bookings_payment_method;
alter table public.trainer_bookings
  add constraint chk_trainer_bookings_payment_method
  check (payment_method in ('cash', 'midtrans'));

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'uq_trainer_bookings_order_id'
  ) then
    alter table public.trainer_bookings
      add constraint uq_trainer_bookings_order_id unique (order_id);
  end if;
end $$;

create index if not exists idx_trainer_bookings_order_id
  on public.trainer_bookings(order_id);

-- 2. Perbarui RPC create_trainer_booking dengan dukungan p_payment_method ('cash' / 'midtrans')
-- Hapus signature lama (6 argumen) agar tidak terjadi ambiguitas overload di PostgREST.
drop function if exists public.create_trainer_booking(uuid, uuid, date[], time, time, text);

create or replace function public.create_trainer_booking(
  p_member_id uuid,
  p_trainer_id uuid,
  p_dates date[],
  p_start_time time,
  p_end_time time,
  p_notes text default null,
  p_payment_method text default 'cash'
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
  v_method text := coalesce(nullif(btrim(p_payment_method), ''), 'cash');
begin
  select id into v_admin_id
  from public.admins
  where auth_user_id = auth.uid();

  if v_admin_id is null then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  if v_method not in ('cash', 'midtrans') then
    raise exception 'Metode pembayaran harus cash atau midtrans';
  end if;

  if p_dates is null or coalesce(array_length(p_dates, 1), 0) = 0 then
    raise exception 'Pilih minimal satu tanggal booking';
  end if;

  if p_end_time <= p_start_time then
    raise exception 'Jam selesai harus lebih besar dari jam mulai';
  end if;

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

  v_total_amount := v_trainer.session_price * array_length(v_unique_dates, 1);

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
    payment_status,
    payment_method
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
    'unpaid',
    v_method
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
    'total_amount', v_total_amount,
    'payment_method', v_method
  );
end;
$$;

-- 3. Perbarui RPC mark_trainer_booking_paid agar khusus metode Tunai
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

  select id, status, payment_status, payment_method, total_amount
  into v_booking
  from public.trainer_bookings
  where id = p_booking_id
  for update;

  if not found then
    raise exception 'Booking tidak ditemukan';
  end if;

  if coalesce(v_booking.payment_method, 'cash') <> 'cash' then
    raise exception 'Pembayaran Midtrans diverifikasi otomatis lewat Midtrans / Cek Status';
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

grant execute on function public.create_trainer_booking(uuid, uuid, date[], time, time, text, text) to authenticated;
grant execute on function public.mark_trainer_booking_paid(uuid) to authenticated;
