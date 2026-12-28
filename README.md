# GymFlow — Aplikasi Manajemen Operasional Gym (Admin Mobile)

Aplikasi Android berbasis **Flutter** dan **Supabase** untuk membantu admin/pengelola satu tempat gym menjalankan administrasi member, paket membership, pembayaran tunai & Midtrans Sandbox, kartu QR & check-in, pengelolaan trainer & booking multi-tanggal, komunikasi WhatsApp Click-to-Chat, serta laporan operasional dengan ekspor **PDF** dan **Excel (.xlsx)**.

Dokumen spesifikasi lengkap tersedia di [`docs/PRD GymFlow.md`](docs/PRD%20GymFlow.md).

---

## 1. Fitur Utama

1. **Splash Animasi & Tema Gelap Solid (`#0B132B`):**
   - Splash pembuka 2,6 detik menggunakan aset logo asli dengan transisi ke banner Dashboard atau tombol Login.
   - Navigasi bawah 5 menu (*Home, Member, Scan, Transaksi, Laporan*) dengan efek *liquid glass* khusus pada bottom bar.
2. **Autentikasi Admin & Profil Gym:**
   - Login/logout Supabase Auth dengan verifikasi tabel `admins` + Row Level Security (RLS).
   - Pengaturan profil tempat gym (ganti foto banner dengan panduan `1200 × 480 px`, nama gym, dan alamat gym).
3. **Dashboard & Perlu Tindakan:**
   - Ringkasan total member, aktif, segera habis (≤ 7 hari), kedaluwarsa, pendapatan bulan berjalan, pembayaran tertunda, dan check-in terbaru.
   - Halaman **Perlu Tindakan** dari ikon lonceng dengan badge jumlah tindakan.
4. **Manajemen Member & Kartu QR Digital:**
   - CRUD member, kode otomatis (`GF-0001`), pencarian, dan filter status.
   - Kartu Member Digital 3D (balik sumbu Y untuk QR besar), buat ulang/nonaktifkan QR via RPC, serta **Simpan / Bagikan Kartu PNG** ukuran potret HP dengan QR besar (otomatis dilewati untuk paket 1 hari).
5. **Paket, Membership, & Pembayaran (Tunai + Midtrans Sandbox):**
   - CRUD paket membership (nonaktifkan paket tanpa merusak riwayat) & proteksi maksimal 1 paket aktif per member.
   - **Tunai:** verifikasi lunas, tolak (wajib alasan), atau batalkan via RPC `verify_cash_payment` dalam satu transaksi database.
   - **Midtrans Sandbox:** transaksi Snap dibuka langsung lewat in-app `WebView`, sinkronisasi otomatis via webhook `midtrans-webhook` (cek SHA-512 signature & idempoten) serta tombol **Cek Status**.
6. **Scan QR, Input ID Manual, & Riwayat Check-in:**
   - Pemindai kamera `mobile_scanner` dan input ID manual (`GF-0001`) dengan konfirmasi nama member.
   - Validasi penuh di database lewat RPC `perform_check_in` (maksimal 1 check-in berhasil per hari WIB).
7. **Data Trainer & Booking Multi-Tanggal:**
   - CRUD trainer dengan harga per sesi (`> 0`).
   - Booking multi-tanggal (anti-bentrok per tanggal, total dihitung ulang di database via RPC `create_trainer_booking`) dan pembayaran tunai booking (`mark_trainer_booking_paid`).
8. **WhatsApp Click-to-Chat & Laporan (PDF + Excel):**
   - Pratinjau template pesan WhatsApp yang tercatat ke tabel `notifications`.
   - Grafik pendapatan `fl_chart`, pemisahan Pendapatan Membership & Pendapatan Trainer, distribusi paket aktif, serta ekspor **PDF** dan **Excel (.xlsx)** rapi 3 sheet sesuai periode.

---

## 2. Struktur Folder

```text
gymflow/
├── assets/images/               # Logo asli, banner gym, dan ilustrasi paket
├── docs/                        # PRD GymFlow v3.1 & referensi desain layar
├── env.example.json             # Contoh file konfigurasi tanpa key rahasia
├── supabase/
│   ├── 01_schema.sql            # Skema tabel & trigger dasar
│   ├── 02_rls.sql               # GRANT & kebijakan RLS khusus admin
│   ├── 03_functions_rpc.sql     # RPC check-in, verifikasi tunai, & regenerasi QR
│   ├── 04_seed.sql              # Seed 5 paket membership awal
│   ├── 05_trainer_booking_upgrade.sql # Harga trainer & RPC booking multi-tanggal
│   └── functions/               # Edge Functions Midtrans (create-payment, check-payment-status, midtrans-webhook)
├── lib/
│   ├── core/                    # Konfigurasi env & gym, palet warna, tema, GoRouter, utilitas
│   ├── shared/                  # Provider Supabase & widget bersama (nav bar liquid glass, shimmer, badge, dll.)
│   └── features/                # Modul fitur (splash, auth, dashboard, members, membership_plans, memberships, payments, check_in, trainers, notifications, reports)
└── test/                        # Unit test & widget test otomatis
```

---

## 3. Cara Menyiapkan & Menjalankan

### A. Backend Supabase
Ikuti panduan langkah demi langkah di [`supabase/README.md`](supabase/README.md) untuk:
1. Menjalankan `01_schema.sql` sampai `05_trainer_booking_upgrade.sql` di Supabase SQL Editor.
2. Membuat akun admin pertama di Supabase Auth & mendaftarkan UID-nya ke tabel `public.admins`.
3. Men-deploy Edge Functions Midtrans Sandbox dan mengatur `MIDTRANS_SERVER_KEY` di Supabase Secrets.

### B. Konfigurasi Key Klien
1. Salin `env.example.json` menjadi `env.json` (`env.json` sudah masuk `.gitignore`).
2. Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` (atau Publishable Key). **Jangan pernah** memasukkan `service_role` key atau Midtrans Server Key ke aplikasi Flutter.

### C. Menjalankan & Membangun APK Android
```powershell
# Instal dependensi
flutter pub get

# Jalankan aplikasi
flutter run --dart-define-from-file=env.json

# Analisis statis & jalankan seluruh pengujian otomatis
flutter analyze
flutter test

# Build APK Release Android
flutter build apk --release --dart-define-from-file=env.json
```

---

## 4. Daftar Cek Pengujian (PRD Bab 10)

- [x] **1–2. Login & Logout Admin:** hanya akun terdaftar di `admins` yang dapat masuk; logout menghapus sesi dan memblokir halaman internal.
- [x] **3–5. CRUD & Validasi Member:** tambah/edit/nonaktifkan member, format nomor WhatsApp ternormalisasi ke `62...`, kode `GF-xxxx` otomatis.
- [x] **6–7. Paket & Membership:** tambah/edit/nonaktifkan paket, pembuatan membership 1 paket aktif per member dengan perhitungan masa berlaku WIB.
- [x] **8. Pembayaran Tunai & Midtrans Sandbox:** verifikasi tunai/tolak dengan alasan via RPC; pembayaran Midtrans Snap in-app + webhook/cek status idempoten.
- [x] **9–14. QR Code, Scan Check-in, & Riwayat:** kartu QR potret HD, regenerasi QR, penolakan membership kedaluwarsa / QR nonaktif / scan ke-2 di hari yang sama oleh RPC `perform_check_in`, serta filter riwayat kunjungan.
- [x] **15. WhatsApp Click-to-Chat:** pratinjau pesan terbuka ke `wa.me` dan tercatat di `notifications`.
- [x] **16. Trainer & Booking Multi-Tanggal:** harga per sesi, deteksi tanggal bentrok, pembayaran tunai booking (`Tandai Lunas`), dan proteksi booking lunas dari pembatalan.
- [x] **17–19. Laporan, Persistensi, & Keamanan RLS:** pendapatan membership & trainer terpisah, grafik `fl_chart`, ekspor PDF & Excel (`.xlsx`), serta akses data terlindungi RLS.
