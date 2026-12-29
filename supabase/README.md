# Panduan Setup Supabase GymFlow

## 1. Urutan Menjalankan Skrip SQL
Buka **Supabase Dashboard → SQL Editor**, lalu jalankan file berikut secara berurutan:

1. `01_schema.sql` — membuat seluruh tabel inti, relasi, constraint, index, dan trigger kode member/QR.
2. `02_rls.sql` — memberikan `GRANT` role `authenticated` dan mengaktifkan Row Level Security (RLS) di semua tabel dan bucket storage khusus untuk user yang terdaftar di `admins`.
3. `03_functions_rpc.sql` — membuat RPC transaksi (`verify_cash_payment`, `perform_check_in`, `regenerate_member_qr`).
4. `04_seed.sql` — mengisi 5 paket membership awal sesuai PRD 5.4.
5. `05_trainer_booking_upgrade.sql` — menambahkan harga per sesi trainer, tabel multi-tanggal `trainer_booking_dates` beserta RLS, dan RPC `create_trainer_booking` serta `mark_trainer_booking_paid`.
6. `06_admin_register.sql` — menambahkan policy `admins_insert_self`, RPC `sync_admin_profile`, serta trigger `trg_on_auth_user_created` agar registrasi admin dari halaman **Daftar Admin** otomatis menyimpan nama ke `public.admins`.
7. `08_trainer_booking_midtrans.sql` — menambahkan dukungan metode pembayaran **Midtrans Sandbox** pada `trainer_bookings` beserta pembaruan RPC `create_trainer_booking` & `mark_trainer_booking_paid`. *(File `07_reset_data_and_seed_trainers.sql` bersifat opsional jika ingin me-reset data member/transaksi dan mengisi 5 trainer contoh).*

Jika menggunakan Edge Functions Midtrans, pastikan `service_role` memiliki hak akses penuh pada schema `public`:
```sql
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
```

## 2. Membuat Akun Admin
Setelah `06_admin_register.sql` dijalankan, Anda dapat langsung mendaftarkan akun admin lewat halaman **Daftar Admin** di aplikasi (cukup mengisi **Nama Admin**, **Email Admin**, dan **Kata Sandi**).

Alternatifnya, akun admin juga dapat dibuat lewat Dashboard Supabase:

1. Buka **Authentication → Users → Add user → Create new user**.
2. Masukkan email dan password admin (centang *Auto Confirm User*).
3. Salin **User UID** yang baru dibuat.
4. Jalankan query berikut di **SQL Editor** dengan mengganti `USER_UID_DARI_AUTH` dan nama admin:

```sql
insert into public.admins (auth_user_id, name)
values ('USER_UID_DARI_AUTH', 'Admin GymFlow');
```

## 3. Deploy Edge Functions Midtrans Sandbox (Tahap 7B)
Pastikan Supabase CLI sudah login dan terhubung ke project Anda (`supabase link --project-ref <PROJECT_REF>`):

1. Simpan Server Key Midtrans Sandbox di Supabase Secrets (jangan pernah taruh di Flutter/Git):
   ```powershell
   supabase secrets set MIDTRANS_SERVER_KEY=SB-Mid-server-XXXX
   ```
2. Deploy 3 Edge Function:
   ```powershell
   supabase functions deploy create-payment
   supabase functions deploy check-payment-status
   supabase functions deploy midtrans-webhook --no-verify-jwt
   ```
3. Pada **Midtrans Sandbox Dashboard → Settings → Configuration → Payment Notification URL**, isi:
   ```text
   https://<PROJECT_REF>.supabase.co/functions/v1/midtrans-webhook
   ```

## 4. Konfigurasi Aplikasi Flutter
1. Salin `env.example.json` ke `env.json` (file `env.json` sudah masuk `.gitignore`).
2. Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (atau Publishable Key dari **Project Settings → API**).
3. Jangan pernah memasukkan `service_role` key atau Midtrans Server Key ke `env.json` maupun kode Flutter.
4. Jalankan aplikasi dengan:

```powershell
flutter run --dart-define-from-file=env.json
```
