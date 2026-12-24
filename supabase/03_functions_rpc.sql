-- ============================================================================
-- GymFlow - 03_functions_rpc.sql
-- Fungsi RPC untuk verifikasi pembayaran & validasi check-in dalam satu transaksi.
-- Jalankan setelah 02_rls.sql.
-- ============================================================================

-- 1. RPC Verifikasi Pembayaran Tunai (satu transaksi database)
create or replace function public.verify_cash_payment(
  p_payment_id uuid,
  p_action text,
  p_reject_reason text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin_id uuid;
  v_payment record;
  v_today_wib date;
  v_latest_end_date date;
  v_start_date date;
  v_end_date date;
begin
  select id into v_admin_id
  from public.admins
  where auth_user_id = auth.uid();

  if v_admin_id is null then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  if p_action not in ('paid', 'rejected', 'cancelled') then
    raise exception 'Aksi tidak valid: %', p_action;
  end if;

  select
    p.id,
    p.membership_id,
    p.method,
    p.status,
    m.member_id,
    mp.duration_days
  into v_payment
  from public.payments p
  join public.memberships m on m.id = p.membership_id
  join public.membership_plans mp on mp.id = m.plan_id
  where p.id = p_payment_id
  for update of p, m;

  if not found then
    raise exception 'Transaksi tidak ditemukan';
  end if;

  if v_payment.status <> 'pending' then
    raise exception 'Transaksi sudah diproses dengan status %', v_payment.status;
  end if;

  if p_action = 'paid' and v_payment.method <> 'cash' then
    raise exception 'Verifikasi manual hanya berlaku untuk pembayaran tunai';
  end if;

  if p_action = 'rejected' and (p_reject_reason is null or btrim(p_reject_reason) = '') then
    raise exception 'Alasan penolakan wajib diisi';
  end if;

  if p_action = 'paid' then
    v_today_wib := (now() at time zone 'Asia/Jakarta')::date;

    select max(m2.end_date)
    into v_latest_end_date
    from public.memberships m2
    where m2.member_id = v_payment.member_id
      and m2.status = 'active'
      and m2.end_date >= v_today_wib
      and m2.id <> v_payment.membership_id;

    if v_latest_end_date is not null then
      v_start_date := v_latest_end_date + 1;
    else
      v_start_date := v_today_wib;
    end if;

    -- PRD 5.5: Tanggal berakhir = tanggal mulai + durasi - 1 hari
    v_end_date := v_start_date + (v_payment.duration_days - 1);

    update public.payments
    set status = 'paid',
        verified_at = now(),
        verified_by = v_admin_id
    where id = p_payment_id;

    update public.memberships
    set start_date = v_start_date,
        end_date = v_end_date,
        status = 'active'
    where id = v_payment.membership_id;

    return jsonb_build_object(
      'payment_id', p_payment_id,
      'status', 'paid',
      'membership_status', 'active',
      'start_date', v_start_date,
      'end_date', v_end_date
    );
  else
    update public.payments
    set status = p_action,
        reject_reason = case
          when p_action = 'rejected' then btrim(p_reject_reason)
          else reject_reason
        end,
        verified_at = now(),
        verified_by = v_admin_id
    where id = p_payment_id;

    update public.memberships
    set status = 'cancelled'
    where id = v_payment.membership_id;

    return jsonb_build_object(
      'payment_id', p_payment_id,
      'status', p_action,
      'membership_status', 'cancelled'
    );
  end if;
end;
$$;

-- 2. RPC Validasi Check-in Member (QR atau Manual) dalam satu transaksi
create or replace function public.perform_check_in(
  p_identifier text,
  p_method text default 'qr'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_admin_id uuid;
  v_member record;
  v_membership record;
  v_today_wib date;
  v_already_checked_in boolean;
  v_check_in_id uuid;
  v_remaining_days int;
begin
  select id into v_admin_id
  from public.admins
  where auth_user_id = auth.uid();

  if v_admin_id is null then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  if p_method not in ('qr', 'manual') then
    raise exception 'Metode check-in tidak valid';
  end if;

  v_today_wib := (now() at time zone 'Asia/Jakarta')::date;

  if p_method = 'qr' then
    select * into v_member
    from public.members
    where qr_token = btrim(p_identifier);
  else
    select * into v_member
    from public.members
    where upper(code) = upper(btrim(p_identifier));
  end if;

  -- 1. Member / QR tidak dikenal
  if not found then
    insert into public.check_ins (member_id, method, result, reason, admin_id)
    values (null, p_method, 'rejected', 'QR Code atau ID member tidak dikenal', v_admin_id)
    returning id into v_check_in_id;

    return jsonb_build_object(
      'success', false,
      'check_in_id', v_check_in_id,
      'reason', 'QR Code atau ID member tidak dikenal'
    );
  end if;

  -- 2. QR dinonaktifkan
  if p_method = 'qr' and not v_member.qr_active then
    insert into public.check_ins (member_id, method, result, reason, admin_id)
    values (v_member.id, p_method, 'rejected', 'QR Code member sedang dinonaktifkan', v_admin_id)
    returning id into v_check_in_id;

    return jsonb_build_object(
      'success', false,
      'check_in_id', v_check_in_id,
      'member_id', v_member.id,
      'member_name', v_member.name,
      'member_code', v_member.code,
      'reason', 'QR Code member sedang dinonaktifkan'
    );
  end if;

  -- 3. Member nonaktif
  if not v_member.is_active then
    insert into public.check_ins (member_id, method, result, reason, admin_id)
    values (v_member.id, p_method, 'rejected', 'Status member dinonaktifkan', v_admin_id)
    returning id into v_check_in_id;

    return jsonb_build_object(
      'success', false,
      'check_in_id', v_check_in_id,
      'member_id', v_member.id,
      'member_name', v_member.name,
      'member_code', v_member.code,
      'reason', 'Status member dinonaktifkan'
    );
  end if;

  -- 4. Cek membership aktif + pembayaran lunas + belum kedaluwarsa
  select
    m.id,
    m.start_date,
    m.end_date,
    m.status,
    mp.name as plan_name,
    mp.price as plan_price
  into v_membership
  from public.memberships m
  join public.membership_plans mp on mp.id = m.plan_id
  join public.payments p on p.membership_id = m.id
  where m.member_id = v_member.id
    and m.status = 'active'
    and p.status = 'paid'
    and m.start_date <= v_today_wib
    and m.end_date >= v_today_wib
  order by m.end_date desc
  limit 1;

  if not found then
    -- Tandai membership yang sudah melewati end_date menjadi expired
    update public.memberships
    set status = 'expired'
    where member_id = v_member.id
      and status = 'active'
      and end_date < v_today_wib;

    insert into public.check_ins (member_id, method, result, reason, admin_id)
    values (v_member.id, p_method, 'rejected', 'Masa aktif keanggotaan kedaluwarsa atau belum aktif', v_admin_id)
    returning id into v_check_in_id;

    return jsonb_build_object(
      'success', false,
      'check_in_id', v_check_in_id,
      'member_id', v_member.id,
      'member_name', v_member.name,
      'member_code', v_member.code,
      'reason', 'Masa aktif keanggotaan kedaluwarsa atau belum aktif'
    );
  end if;

  -- 5. Maksimal satu kali check-in berhasil per hari (WIB)
  select exists (
    select 1
    from public.check_ins ci
    where ci.member_id = v_member.id
      and ci.result = 'success'
      and (ci.checked_in_at at time zone 'Asia/Jakarta')::date = v_today_wib
  ) into v_already_checked_in;

  if v_already_checked_in then
    insert into public.check_ins (member_id, method, result, reason, admin_id)
    values (v_member.id, p_method, 'rejected', 'Member sudah melakukan check-in hari ini', v_admin_id)
    returning id into v_check_in_id;

    return jsonb_build_object(
      'success', false,
      'check_in_id', v_check_in_id,
      'member_id', v_member.id,
      'member_name', v_member.name,
      'member_code', v_member.code,
      'reason', 'Member sudah melakukan check-in hari ini'
    );
  end if;

  -- 6. Check-in berhasil
  insert into public.check_ins (member_id, method, result, reason, admin_id)
  values (v_member.id, p_method, 'success', null, v_admin_id)
  returning id into v_check_in_id;

  v_remaining_days := (v_membership.end_date - v_today_wib) + 1;

  return jsonb_build_object(
    'success', true,
    'check_in_id', v_check_in_id,
    'member_id', v_member.id,
    'member_name', v_member.name,
    'member_code', v_member.code,
    'plan_name', v_membership.plan_name,
    'end_date', v_membership.end_date,
    'remaining_days', v_remaining_days,
    'method', p_method,
    'checked_in_at', now()
  );
end;
$$;

-- 3. RPC Regenerasi Token QR Member
create or replace function public.regenerate_member_qr(p_member_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_new_token text;
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak: pengguna bukan admin';
  end if;

  v_new_token := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');

  update public.members
  set qr_token = v_new_token,
      qr_active = true
  where id = p_member_id;

  if not found then
    raise exception 'Member tidak ditemukan';
  end if;

  return v_new_token;
end;
$$;
