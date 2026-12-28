-- ============================================================================
-- GymFlow - 06_admin_register.sql
-- Dukungan registrasi admin langsung dari aplikasi (Nama, Email, Kata Sandi)
-- serta sinkronisasi otomatis ke tabel public.admins untuk RLS & sapaan Dashboard.
-- Jalankan di Supabase SQL Editor setelah 01..05.
-- ============================================================================

-- 1. Policy INSERT agar user baru dapat mendaftarkan baris profil admin miliknya sendiri
drop policy if exists "admins_insert_self" on public.admins;
create policy "admins_insert_self"
  on public.admins for insert
  to authenticated
  with check (auth_user_id = auth.uid());

-- 2. RPC sinkronisasi profil admin (idempoten, menyamakan nama di public.admins)
create or replace function public.sync_admin_profile(p_name text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_name text := coalesce(nullif(btrim(p_name), ''), 'Admin');
  v_admin public.admins%rowtype;
begin
  if v_uid is null then
    raise exception 'Sesi autentikasi tidak ditemukan';
  end if;

  insert into public.admins (auth_user_id, name)
  values (v_uid, v_clean_name)
  on conflict (auth_user_id) do update
    set name = v_clean_name
  returning * into v_admin;

  return jsonb_build_object(
    'id', v_admin.id,
    'auth_user_id', v_admin.auth_user_id,
    'name', v_admin.name
  );
end;
$$;

grant execute on function public.sync_admin_profile(text) to authenticated;

-- 3. Trigger otomatis saat akun baru dibuat lewat Supabase Auth signUp
-- Memastikan baris public.admins tetap terbuat meskipun fitur Confirm Email aktif.
create or replace function public.handle_new_admin_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text;
begin
  v_name := coalesce(
    nullif(btrim(new.raw_user_meta_data->>'name'), ''),
    nullif(btrim(split_part(coalesce(new.email, ''), '@', 1)), ''),
    'Admin'
  );

  insert into public.admins (auth_user_id, name)
  values (new.id, v_name)
  on conflict (auth_user_id) do update
    set name = excluded.name;

  return new;
end;
$$;

drop trigger if exists trg_on_auth_user_created on auth.users;
create trigger trg_on_auth_user_created
after insert on auth.users
for each row
execute function public.handle_new_admin_user();
