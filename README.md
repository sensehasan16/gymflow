<div align="center">
  <img src="assets/images/logo_mark.png" alt="GymFlow Logo" width="120" />
  <h1>GymFlow</h1>
  <p>Aplikasi Android berbasis Flutter dan Supabase untuk membantu admin satu tempat gym mengelola member, paket membership, pembayaran tunai &amp; Midtrans Sandbox, kartu QR check-in, booking trainer, serta laporan operasional.</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-3.10%2B-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Supabase-PostgreSQL%20%2B%20Edge%20Functions-3ECF8E?logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Midtrans-Snap%20Sandbox-002855" alt="Midtrans" />
    <img src="https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white" alt="Android" />
  </p>
</div>

---

Dokumen spesifikasi produk lengkap tersedia di [`docs/PRD GymFlow.md`](docs/PRD%20GymFlow.md), dan panduan backend tersedia di [`supabase/README.md`](supabase/README.md).

---

## Alur Operasional Aplikasi

```mermaid
flowchart LR
  A["1. Login Admin"] --> B["2. Tambah Member"]
  B --> C["3. Pilih Paket"]
  C --> D["4. Bayar (Tunai / Midtrans)"]
  D --> E["5. Kartu QR Digital"]
  E --> F["6. Scan / Check-in"]
  F --> G["7. Laporan (PDF & Excel)"]

  D -. "Verifikasi RPC / Webhook" .-> E
  F -. "Validasi RPC perform_check_in" .-> G
```

1. **Login Admin:** Admin masuk menggunakan akun Supabase Auth yang terdaftar di tabel `public.admins` (dilindungi RLS).
2. **Tambah Member:** Admin mencatat data member dan sistem otomatis membuat kode unik (`GF-0001`) serta token QR.
3. **Pilih Paket:** Admin memilih paket aktif (1 member dibatasi maksimal 1 paket aktif/tertunda pada satu waktu).
4. **Bayar:** Pembayaran **Tunai** diverifikasi lewat RPC `verify_cash_payment`, sedangkan **Non-tunai (Midtrans Sandbox)** diproses lewat in-app Snap `WebView` dan disinkronkan via webhook `midtrans-webhook` atau tombol **Cek Status**.
5. **Kartu QR Digital:** Setelah membership aktif, kartu QR 3D siap disimpan/dibagikan dalam format PNG potret HD ke WhatsApp member (paket harian 1 hari otomatis tidak memakai kartu QR).
6. **Check-in:** Kedatangan member dipindai lewat kamera QR atau input kode manual dengan konfirmasi nama, divalidasi penuh di database melalui RPC `perform_check_in` (maksimal 1 kali per hari WIB).
7. **Laporan:** Seluruh transaksi membership, pembayaran booking trainer, dan kunjungan terangkum dalam grafik `fl_chart` serta dapat diekspor ke **PDF** dan **Excel (`.xlsx`)** sesuai periode.

---

## Fitur Utama

1. **Splash Animasi & Navigasi Gelap Solid (`#0B132B`):**
   - Splash pembuka 2,6 detik menggunakan aset asli (`logo_mark.png` & `logo_wordmark.png`) dengan transisi menyusut ke kartu banner Dashboard atau tombol Masuk (menghormati pengaturan kurangi animasi perangkat).
   - Navigasi bawah 5 menu (*Home, Member, Scan, Transaksi, Laporan*) dengan efek *liquid glass* khusus pada bottom navigation bar.
2. **Autentikasi Admin (Login & Register) & Pengaturan Profil Gym:**
   - Registrasi akun admin langsung dari aplikasi (hanya **Nama**, **Email**, dan **Kata Sandi**) yang otomatis menyinkronkan nama ke `public.admins` dan sapaan `Halo, <Nama>` di Dashboard.
   - Login/logout Supabase Auth dengan pemeriksaan tabel `admins` dan Row Level Security (RLS) penuh.
   - Menu profil di Dashboard untuk mengganti nama gym, alamat gym, serta foto banner gym (dilengkapi panduan ukuran `1200 × 480 px` rasio `5:2`).
3. **Dashboard & Halaman Perlu Tindakan:**
   - Statistik total member, aktif, segera habis (≤ 7 hari), kedaluwarsa, pendapatan bulan berjalan, pembayaran tertunda, dan check-in terbaru.
   - Ikon lonceng dengan badge jumlah tindakan membuka halaman **Perlu Tindakan** (pembayaran menunggu verifikasi & membership segera berakhir).
4. **Manajemen Member & Kartu Member Digital 3D:**
   - CRUD member, pencarian nama/kode/WhatsApp, filter status, dan normalisasi nomor WhatsApp otomatis (`628...`).
   - Kartu member interaktif (ketuk untuk membalik 3D sumbu Y ke tampilan QR besar), regenerasi/nonaktifkan QR via RPC `regenerate_member_qr`, serta ekspor **Simpan / Bagikan Kartu PNG** potret HP dengan QR besar.
5. **Paket, Membership, & Pembayaran (Tunai + Midtrans Sandbox):**
   - Tab terpadu **Transaksi | Membership | Paket** dengan posisi tab tersimpan.
   - **Tunai:** tombol **Verifikasi Lunas**, **Tolak** (wajib alasan pada `reject_reason`), dan **Batalkan** dalam satu transaksi RPC `verify_cash_payment`.
   - **Midtrans Sandbox:** harga diambil langsung dari database oleh Edge Function `create-payment`, halaman pembayaran Snap tampil di dalam aplikasi (`WebView`), pembaruan status idempoten oleh `midtrans-webhook` (verifikasi SHA-512 `signature_key`, nominal, dan `order_id`), serta tombol **Cek Status** (`check-payment-status`).
6. **Scan QR, Input ID Manual, & Riwayat Check-in:**
   - Pemindai kamera `mobile_scanner` dengan animasi garis pindai serta opsi **Input ID Manual** (`GF-0001`) dengan dialog konfirmasi nama member sebelum disimpan.
   - Validasi masa aktif, status QR, dan batas 1 check-in per hari WIB di database melalui RPC `perform_check_in`, lengkap dengan tab riwayat kunjungan.
7. **Data Trainer & Booking Multi-Tanggal:**
   - CRUD trainer dengan harga per sesi wajib (`> 0`).
   - Booking trainer multi-tanggal (tidak boleh tanggal lampau, tanggal ganda dibersihkan, cek bentrok jadwal per tanggal, dan total biaya dihitung ulang di database via RPC `create_trainer_booking`).
   - Pembayaran booking tunai dengan tombol **Tandai Lunas** (`mark_trainer_booking_paid`), aturan anti-pembatalan setelah lunas, serta dukungan aman untuk data booking lama tanpa harga.
8. **WhatsApp Click-to-Chat & Laporan (PDF + Excel):**
   - Pratinjau pesan WhatsApp sebelum membuka `wa.me` dan pencatatan riwayat pengiriman ke tabel `notifications`.
   - Laporan periode (*Minggu Ini, Bulan Ini, 3 Bulan, Tahun Ini*) dengan grafik `fl_chart`, pemisahan **Pendapatan Membership** dan **Pendapatan Trainer**, distribusi paket aktif, serta ekspor **PDF** dan **Excel (`.xlsx` 3 sheet rapi)**.

---

## Struktur Folder

```text
gymflow/
├── assets/
│   └── images/                          # Logo asli (logo_mark, logo_wordmark, app_icon), banner gym, & gambar paket
├── docs/
│   ├── design/                          # Referensi desain layar aplikasi
│   └── PRD GymFlow.md                   # Dokumen kebutuhan produk (PRD v3.1 + revisi)
├── env.example.json                     # Contoh konfigurasi klien Flutter tanpa key asli
├── supabase/
│   ├── 01_schema.sql                    # Skema tabel inti, constraint, index, & trigger kode/QR
│   ├── 02_rls.sql                       # GRANT & kebijakan RLS khusus admin terdaftar
│   ├── 03_functions_rpc.sql             # RPC verify_cash_payment, perform_check_in, regenerate_member_qr
│   ├── 04_seed.sql                      # Seed 5 paket membership awal
│   ├── 05_trainer_booking_upgrade.sql   # Harga sesi trainer, tabel multi-tanggal, & RPC booking trainer
│   ├── 06_admin_register.sql            # Policy, RPC, & trigger sinkronisasi registrasi admin baru
│   ├── README.md                        # Panduan setup SQL, akun admin, & Edge Functions
│   └── functions/
│       ├── _shared/midtrans_helper.ts   # Verifikasi admin, SHA-512 signature, & update pembayaran idempoten
│       ├── create-payment/index.ts      # Edge Function pembuat transaksi Midtrans Snap (wajib JWT admin)
│       ├── check-payment-status/index.ts# Edge Function sinkronisasi status order Midtrans (wajib JWT admin)
│       └── midtrans-webhook/index.ts    # Edge Function penerima notifikasi webhook Midtrans (--no-verify-jwt)
├── lib/
│   ├── main.dart                        # Inisialisasi Supabase, format lokal Indonesia, & kunci orientasi potret
│   ├── app.dart                         # MaterialApp.router dengan tema gelap GymFlow
│   ├── core/                            # Konfigurasi env & gym, tema warna, GoRouter, & utilitas format/WA
│   ├── shared/                          # Provider Supabase & komponen UI bersama (liquid glass nav, shimmer, badge)
│   └── features/
│       ├── splash/                      # Splash screen animasi logo asli
│       ├── auth/                        # Login admin & model profil admin
│       ├── dashboard/                   # Dashboard, Perlu Tindakan, & pengaturan profil/banner gym
│       ├── members/                     # CRUD member, Kartu Member Digital 3D, & ekspor kartu PNG
│       ├── membership_plans/            # CRUD paket membership
│       ├── memberships/                 # Pembuatan & daftar masa aktif membership
│       ├── payments/                    # Transaksi tunai, Midtrans Snap WebView, & detail pembayaran
│       ├── check_in/                    # Scanner kamera QR, input ID manual, layar hasil, & riwayat kunjungan
│       ├── trainers/                    # CRUD trainer & booking multi-tanggal
│       ├── notifications/               # Pratinjau WhatsApp Click-to-Chat & pencatatan log notifikasi
│       └── reports/                     # Statistik laporan, grafik fl_chart, ekspor PDF & Excel (.xlsx)
└── test/                                # Pengujian unit & widget otomatis
```

---

## Cara Menyiapkan & Menjalankan

### 1. Prasyarat
- Flutter SDK `^3.10.7` dan Android SDK (untuk build/run Android).
- Proyek **Supabase** aktif dan **Supabase CLI** (untuk deploy Edge Functions Midtrans).
- Akun **Midtrans Sandbox** (untuk mendapatkan Server Key Sandbox).

### 2. Setup Database Supabase & Akun Admin
1. Buka **Supabase Dashboard → SQL Editor**, lalu jalankan file di folder `supabase/` secara berurutan:
   1. `supabase/01_schema.sql`
   2. `supabase/02_rls.sql`
   3. `supabase/03_functions_rpc.sql`
   4. `supabase/04_seed.sql`
   5. `supabase/05_trainer_booking_upgrade.sql`
   6. `supabase/06_admin_register.sql`
2. Daftarkan akun admin baru langsung melalui halaman **Daftar Admin** di aplikasi (isi **Nama Admin**, **Email Admin**, dan **Kata Sandi**), atau buat lewat **Authentication → Users → Add user** lalu tambahkan ke `public.admins`:
   ```sql
   insert into public.admins (auth_user_id, name)
   values ('00000000-0000-0000-0000-000000000000', 'Admin Contoh');
   ```

### 3. Variabel Environment & Secrets (Aplikasi + Edge Functions)

Seluruh nama variabel berikut sesuai dengan yang dibaca langsung di kode (`lib/core/config/env_config.dart` dan `supabase/functions/`):

| Lokasi | Nama Variabel / Secret | Keterangan |
| :--- | :--- | :--- |
| `env.json` (Flutter) | `SUPABASE_URL` | URL proyek Supabase (`https://PROJECT_REF.supabase.co`). |
| `env.json` (Flutter) | `SUPABASE_ANON_KEY` | Anon / Publishable Key Supabase untuk klien Flutter. |
| Supabase Secrets | `MIDTRANS_SERVER_KEY` | **Wajib disetel manual.** Server Key Midtrans Sandbox (`SB-Mid-server-CONTOH_KEY`). |
| Supabase Edge Runtime | `SUPABASE_URL` | Otomatis disediakan Supabase pada runtime Edge Functions. |
| Supabase Edge Runtime | `SUPABASE_ANON_KEY` | Otomatis disediakan Supabase untuk memverifikasi sesi JWT admin di `requireAdmin`. |
| Supabase Edge Runtime | `SUPABASE_SERVICE_ROLE_KEY` | Otomatis disediakan Supabase di sisi server Edge Functions (jangan pernah ditaruh di Flutter). |

Deploy ketiga Edge Function Midtrans Sandbox:

```powershell
# Hubungkan CLI ke proyek Supabase Anda
supabase link --project-ref PROJECT_REF

# Simpan Server Key Midtrans Sandbox di Supabase Secrets (hanya di server, tidak di Git/Flutter)
supabase secrets set MIDTRANS_SERVER_KEY=SB-Mid-server-CONTOH_KEY

# Deploy ketiga Edge Function
supabase functions deploy create-payment
supabase functions deploy check-payment-status
supabase functions deploy midtrans-webhook --no-verify-jwt
```

Atur **Payment Notification URL** di **Midtrans Sandbox Dashboard → Settings → Configuration** ke:

```text
https://PROJECT_REF.supabase.co/functions/v1/midtrans-webhook
```

### 4. Konfigurasi & Menjalankan Aplikasi Flutter
1. Salin `env.example.json` menjadi `env.json` (`env.json` sudah masuk `.gitignore`):
   ```json
   {
     "SUPABASE_URL": "https://PROJECT_REF.supabase.co",
     "SUPABASE_ANON_KEY": "YOUR_SUPABASE_ANON_KEY"
   }
   ```
2. Jalankan perintah berikut di terminal:
   ```powershell
   # Unduh paket dependensi
   flutter pub get

   # Jalankan aplikasi di perangkat/emulator Android
   flutter run --dart-define-from-file=env.json

   # Jalankan analisis statis & pengujian otomatis
   flutter analyze
   flutter test

   # Bangun APK Release Android
   flutter build apk --release --dart-define-from-file=env.json
   ```

---

## Daftar Cek Pengujian

Daftar di bawah ini memisahkan pengujian otomatis yang **sudah dijalankan dan lulus** melalui `flutter analyze` serta `flutter test` (`test/core_utils_test.dart`, `test/models_and_exporters_test.dart`, `test/widget_test.dart`) dari pengujian integrasi manual di perangkat fisik/layanan eksternal.

### Teruji Otomatis (`flutter analyze` & `flutter test`)
- [x] Analisis statis seluruh kode Dart (`flutter analyze` bersih tanpa error/warning).
- [x] Transisi splash screen animasi ke navigasi utama 5 menu (*Home, Member, Scan, Transaksi, Laporan*).
- [x] Validasi form Login Admin saat email dan kata sandi kosong dalam Bahasa Indonesia.
- [x] Pemangkasan dan fallback nama profil admin (`AdminProfile`) serta konfigurasi nama/alamat gym (`GymConfig`).
- [x] Normalisasi nomor WhatsApp lokal (`08xx`, `+62xx`, `8xx` → `628xx`), penolakan nomor tidak valid, dan pembentukan URL Click-to-Chat `wa.me`.
- [x] Deteksi paket harian 1 hari (`isDailyPlanOnly`) agar tidak menampilkan kartu QR member.
- [x] Pemetaan respons RPC `perform_check_in` (`CheckInResult`) dan tampilan layar hasil **Check-in Berhasil!** maupun **Check-in Ditolak**.
- [x] Aturan ketat status pembayaran & pembatalan booking trainer (`canMarkPaid`, `canCancelOrReject`, serta keamanan data booking lama tanpa `total_amount`).
- [x] Format mata uang Rupiah, format tanggal Indonesia & waktu WIB, ekspor dokumen laporan **PDF** valid (`%PDF-`), dan ekspor laporan **Excel (`.xlsx`)** rapi 3 sheet (*Ringkasan*, *Rincian Pendapatan*, *Distribusi Paket*).

### Pengujian Integrasi & Perangkat Fisik (Verifikasi Manual dengan Supabase/Midtrans Aktif)
- [ ] Login & logout akun admin langsung ke proyek Supabase aktif serta pemblokiran akun non-admin oleh RLS.
- [ ] Operasi CRUD langsung ke database Supabase untuk Member, Paket Membership, Membership, dan Trainer.
- [ ] Eksekusi RPC `verify_cash_payment` untuk pelunasan/penolakan pembayaran tunai di Supabase.
- [ ] Pembayaran non-tunai end-to-end di Midtrans Sandbox (Snap `WebView`, notifikasi `midtrans-webhook`, dan tombol **Cek Status**).
- [ ] Pemindaian QR langsung memakai kamera belakang perangkat Android dan validasi RPC `perform_check_in` terhadap data member live (aktif, kedaluwarsa, QR nonaktif, dan scan ke-2 di hari yang sama).
- [ ] Penyimpanan multi-tanggal RPC `create_trainer_booking` (uji penolakan tanggal bentrok) dan pelunasan tunai `mark_trainer_booking_paid` di database live.
- [ ] Pembukaan aplikasi WhatsApp eksternal dari perangkat Android melalui pratinjau Click-to-Chat dan penyimpanan log ke tabel `notifications`.
