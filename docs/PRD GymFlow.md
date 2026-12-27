# PRODUCT REQUIREMENTS DOCUMENT (PRD)
# GYMFLOW — APLIKASI MANAJEMEN GYM BERBASIS MOBILE

**Versi:** 3.1  
**Platform:** Android  
**Framework:** Flutter (Dart)  
**Backend dan Database:** Supabase (PostgreSQL)  
**Komunikasi:** WhatsApp Click-to-Chat  
**Payment Gateway:** Midtrans Sandbox (fitur inti)  
**Model Operasional:** Satu tempat gym (single gym)  
**Pengguna Aplikasi:** Admin/Pengelola gym

---

## 1. Pendahuluan

### 1.1 Latar Belakang

Pengelolaan gym mencakup pendaftaran anggota, pengaturan paket keanggotaan, pembayaran, pencatatan kunjungan, pengelolaan trainer, dan pembuatan laporan. Jika proses tersebut dilakukan secara manual, pengelola dapat kesulitan mencari data, memantau masa berlaku membership, dan menyusun laporan operasional.

GymFlow adalah aplikasi manajemen gym berbasis Android yang membantu pengelola menjalankan kegiatan administrasi melalui satu aplikasi. Aplikasi dibangun menggunakan Flutter dan menggunakan Supabase sebagai backend serta database.

GymFlow hanya digunakan oleh admin/pengelola. Member dan trainer tidak perlu memasang aplikasi atau memiliki akun untuk masuk. Komunikasi dengan member dilakukan melalui WhatsApp. Member memperoleh QR Code unik yang dapat ditunjukkan saat datang ke gym. Admin memindai QR Code tersebut untuk memeriksa keanggotaan dan mencatat kunjungan.

### 1.2 Tujuan

1. Memusatkan pengelolaan data member dalam satu aplikasi.
2. Mengelola paket dan masa berlaku membership.
3. Mencatat dan memverifikasi pembayaran.
4. Mempercepat check-in menggunakan QR Code.
5. Menyimpan riwayat kunjungan member.
6. Mengelola data trainer dan booking latihan.
7. Membantu komunikasi dengan member melalui WhatsApp.
8. Menyediakan laporan operasional dan pendapatan gym.

### 1.3 Pengguna dan Hak Akses

| Pengguna | Hak akses |
|---|---|
| Admin/Pengelola | Login ke aplikasi dan mengelola seluruh data serta aktivitas gym. |
| Member | Tidak login ke aplikasi. Menerima informasi, kartu QR, dan pengingat melalui WhatsApp. |
| Trainer | Tidak login ke aplikasi. Data dan booking trainer dikelola oleh admin. |

Versi AAS ini menggunakan satu jenis akun aplikasi, yaitu admin. Akun admin dibuat atau disiapkan melalui Supabase Auth; tidak tersedia pendaftaran akun publik.

---

## 2. Ruang Lingkup dan Prioritas

### 2.1 Fitur Inti

Fitur inti yang diprioritaskan agar aplikasi dapat digunakan dan memenuhi kebutuhan AAS:

1. Login dan logout admin.
2. Dashboard.
3. CRUD data member.
4. CRUD paket membership.
5. Pengelolaan membership.
6. Pencatatan dan verifikasi pembayaran tunai serta pembayaran non-tunai (Midtrans Sandbox).
7. QR Code member.
8. Scan QR dan pencatatan check-in.
9. Riwayat check-in.
10. Laporan dasar.

### 2.2 Fitur Pendukung

Fitur berikut dikerjakan setelah fitur inti berjalan:

1. Pengelolaan data trainer.
2. Pengelolaan booking trainer.
3. WhatsApp Click-to-Chat dan template pesan.
4. Ekspor laporan PDF (Tahap 15).

### 2.3 Batasan Pengguna

- Aplikasi hanya untuk satu tempat gym.
- Hanya admin/pengelola yang login.
- Member tidak memiliki aplikasi atau akun GymFlow.
- Trainer tidak memiliki aplikasi atau akun GymFlow.
- Admin mengoperasikan pendaftaran, pembayaran, pemindaian QR, dan pengelolaan jadwal.

---

## 3. Alur Operasional Aplikasi

### 3.1 Pendaftaran Member Baru

1. Admin login ke GymFlow.
2. Admin membuka menu Member.
3. Admin memilih Tambah Member.
4. Admin mengisi nama, nomor WhatsApp, jenis kelamin, dan alamat jika diperlukan.
5. Sistem memvalidasi input dan menyimpan data ke Supabase.
6. Sistem membuat kode member dan token QR unik.
7. Admin dapat membuka detail member dan mengirim informasi pendaftaran serta kartu QR melalui WhatsApp.

### 3.2 Pembelian Membership

1. Admin membuka detail member.
2. Admin memilih Buat Membership atau Perpanjang Membership.
3. Admin memilih paket yang tersedia.
4. Sistem menampilkan harga, durasi, dan perkiraan masa berlaku.
5. Sistem membuat catatan transaksi dengan status `pending`.
6. Untuk metode **Tunai**: member membayar tunai kepada admin, lalu admin menekan **"Verifikasi Lunas"** (diproses lewat RPC dalam satu transaksi database).
7. Untuk metode **Non-tunai (Midtrans Sandbox)**: Edge Function `create-payment` membuat transaksi Midtrans Snap dengan `order_id` unik (harga dari database). Halaman pembayaran Midtrans Snap dibuka langsung **di dalam aplikasi (in-app WebView)**, bukan di browser dan tidak dikirim ke WhatsApp saat bayar.
8. Webhook `midtrans-webhook` memperbarui status pembayaran secara idempoten, atau admin dapat menekan **"Cek Status"**.
9. Setelah pembayaran dinyatakan `paid`, membership diaktifkan. Jika transaksi `rejected` atau `cancelled`, membership terkait berstatus `cancelled`.
10. Admin dapat mengirim konfirmasi pembayaran dan informasi masa berlaku melalui WhatsApp.

### 3.3 Check-in Member

1. Member datang ke gym dan menunjukkan QR Code.
2. Admin membuka menu Scan lalu memindai QR.
3. Aplikasi memindai token QR.
4. Backend memvalidasi QR, status member, membership, dan pembayaran.
5. Jika seluruh persyaratan terpenuhi, backend menyimpan check-in.
6. Aplikasi menampilkan hasil berhasil beserta nama member dan waktu kunjungan.
7. Jika tidak valid, aplikasi menampilkan alasan penolakan, misalnya QR tidak dikenal atau membership kedaluwarsa.

### 3.4 Perpanjangan Membership

1. Admin mencari member.
2. Admin membuka detail member dan riwayat membership.
3. Admin memilih perpanjangan.
4. Admin memilih paket baru.
5. Sistem membuat transaksi pembayaran.
6. Setelah pembayaran terverifikasi, sistem memperbarui atau membuat periode membership berikutnya.
7. Admin mengirim informasi perpanjangan melalui WhatsApp.

### 3.5 Pengelolaan Trainer dan Booking

1. Admin memasukkan data trainer.
2. Admin menerima permintaan booking dari member melalui komunikasi langsung/WhatsApp.
3. Admin mencatat member, trainer, tanggal, dan waktu booking.
4. Admin mengubah status booking menjadi disetujui, ditolak, selesai, atau dibatalkan.
5. Admin dapat mengirim informasi jadwal melalui WhatsApp.

### 3.6 Laporan

Admin memilih periode laporan. Sistem menampilkan ringkasan pendapatan dari transaksi lunas, jumlah member, status membership, dan jumlah check-in pada periode tersebut.

---

## 4. Struktur Halaman dan Navigasi

GymFlow memiliki **14 halaman utama**. Form tambah dan edit member menggunakan satu halaman/form yang sama dengan mode berbeda.

### 4.1 Daftar 14 Halaman

| No. | Halaman | Fungsi |
|---:|---|---|
| 1 | Login | Autentikasi admin menggunakan email dan password. |
| 2 | Dashboard | Ringkasan jumlah member, membership, pendapatan, pembayaran tertunda, dan check-in. |
| 3 | Daftar Member | Menampilkan, mencari, dan memfilter data member. |
| 4 | Form Member | Menambah atau mengubah data member. |
| 5 | Detail Member | Menampilkan profil, status membership, riwayat, dan QR Code member. |
| 6 | Paket Membership | Menambah, mengubah, melihat, dan menonaktifkan paket. |
| 7 | Membership | Membuat, melihat, dan memperpanjang membership. |
| 8 | Transaksi | Menampilkan daftar pembayaran dan statusnya. |
| 9 | Detail Transaksi | Menampilkan rincian transaksi serta melakukan verifikasi pembayaran manual. |
| 10 | QR Scanner | Memindai QR Code member untuk proses check-in. |
| 11 | Riwayat Check-in | Menampilkan daftar kunjungan member. |
| 12 | Data Trainer | Mengelola informasi trainer. |
| 13 | Booking Trainer | Mencatat dan mengelola jadwal booking trainer. |
| 14 | Laporan | Menampilkan ringkasan pendapatan dan aktivitas gym. |

Halaman profil/pengaturan admin, dialog konfirmasi, dan komponen seperti pencarian/filter merupakan bagian pendukung, bukan halaman utama dalam hitungan 14 halaman.

### 4.2 Bottom Navigation

Navigasi utama menggunakan lima menu:

| Menu | Halaman yang dapat diakses |
|---|---|
| Home | Dashboard |
| Member | Daftar Member, Form Member, Detail Member |
| Transaksi | Paket Membership, Membership, Transaksi, Detail Transaksi |
| Scan | QR Scanner, Riwayat Check-in, Data Trainer, Booking Trainer |
| Laporan | Laporan |

Halaman Login ditampilkan sebelum admin terautentikasi. Halaman detail dan form dibuka dari halaman induknya, bukan sebagai menu bottom navigation tersendiri.

---

## 5. Kebutuhan Fungsional

### 5.1 Login dan Logout Admin

- Admin login menggunakan email dan password Supabase Auth.
- Sistem memvalidasi input dan menampilkan pesan jika login gagal.
- Admin dapat logout.
- Halaman internal hanya dapat diakses jika terdapat session admin yang valid.
- Tidak tersedia registrasi publik untuk member maupun trainer.
- Akses data dibatasi melalui Row Level Security (RLS).

### 5.2 Dashboard

Dashboard menampilkan:
- Total member terdaftar.
- Member dengan membership aktif.
- Membership yang mendekati tanggal berakhir.
- Membership kedaluwarsa.
- Pendapatan pada periode berjalan.
- Pembayaran yang menunggu verifikasi.
- Jumlah check-in hari ini.
- Aktivitas terbaru.

Pendapatan hanya dihitung dari transaksi berstatus lunas/`paid`.

### 5.3 Manajemen Member

Admin dapat:
- Menambah member.
- Melihat daftar dan detail member.
- Mengubah data member.
- Mencari berdasarkan nama, kode member, atau nomor WhatsApp.
- Memfilter berdasarkan status.
- Menonaktifkan member.
- Melihat membership dan riwayat pembayaran.
- Menampilkan dan membagikan QR Code.
- Membuka WhatsApp untuk menghubungi member.

Data member minimal:
- ID UUID.
- Kode member, misalnya `GF-0001`.
- Nama lengkap.
- Nomor WhatsApp.
- Jenis kelamin.
- Alamat (opsional).
- Tanggal pendaftaran.
- Status aktif/nonaktif.

Nomor WhatsApp divalidasi dan disimpan dalam format internasional agar dapat digunakan untuk tautan WhatsApp.

### 5.4 Paket Membership

Admin dapat menambah, melihat, mengubah, dan menonaktifkan paket. Data paket meliputi nama, durasi, harga, deskripsi, dan status.

Contoh data demonstrasi (harga dapat diubah):
| Paket | Durasi | Harga contoh |
|---|---:|---:|
| Harian | 1 hari | Rp25.000 |
| Mingguan | 7 hari | Rp100.000 |
| Bulanan | 30 hari | Rp250.000 |
| 3 Bulan | 90 hari | Rp650.000 |
| Tahunan | 365 hari | Rp2.400.000 |

Paket yang sudah digunakan dalam transaksi tidak dihapus secara permanen; paket dinonaktifkan agar riwayat transaksi tetap konsisten.

### 5.5 Membership

- Admin memilih member dan paket.
- Sistem menyimpan tanggal mulai dan tanggal berakhir.
- Sistem mencatat status membership.
- Admin dapat memperpanjang membership.
- Membership aktif setelah pembayaran terverifikasi.
- Riwayat periode sebelumnya tetap disimpan.

Status:
- `pending_payment`
- `active`
- `expired`
- `cancelled`

Sistem/backend memeriksa tanggal berakhir untuk menentukan apakah membership masih aktif.

Aturan masa berlaku:
- Tanggal berakhir = tanggal mulai + durasi - 1 hari, berlaku sampai pukul 23.59 WIB.
- Perpanjangan saat masih aktif: periode baru mulai sehari setelah periode lama berakhir.
- Perpanjangan setelah kedaluwarsa: periode baru mulai pada tanggal pembayaran diverifikasi.
- "Mendekati berakhir" berarti sisa masa berlaku 7 hari atau kurang.
- Harga paket disalin ke transaksi, sehingga perubahan harga tidak mengubah riwayat.

### 5.6 Pembayaran

Metode pembayaran (fitur inti):
- **Tunai** (`cash`): admin memverifikasi pembayaran dengan menekan tombol **"Verifikasi Lunas"**.
- **Non-tunai / Midtrans Sandbox** (`midtrans`): menggunakan Midtrans Snap yang dibuka langsung di dalam aplikasi (in-app WebView). Tombol **"Verifikasi Lunas"** tidak tersedia untuk metode ini; sebagai gantinya tersedia tombol **"Cek Status"**.

Admin dapat membuat transaksi, melihat detail, memilih metode pembayaran, dan memverifikasi atau menolak/membatalkan pembayaran tunai lewat RPC dalam satu transaksi database.

Status pembayaran:
- `pending`
- `paid`
- `rejected` (penolakan wajib disertai alasan pada kolom `reject_reason`)
- `cancelled`

Aturan dampak ke membership:
- Membership hanya diaktifkan setelah status pembayaran menjadi `paid`.
- Transaksi yang berstatus `rejected` atau `cancelled` membuat membership terkait otomatis berstatus `cancelled`.

### 5.7 Payment Gateway Midtrans (Fitur Inti — Sandbox)

Alur:
1. Edge Function `create-payment` (hanya admin login) membuat transaksi Midtrans Snap dengan `order_id` unik. Harga/nominal diambil langsung dari database, bukan dari aplikasi Flutter.
2. Aplikasi membuka halaman pembayaran Midtrans Snap langsung di dalam aplikasi melalui **in-app WebView** (tanpa membuka browser eksternal dan tanpa mengirim link pembayaran ke WhatsApp member).
3. Pengiriman ke WhatsApp hanya untuk **kartu member** setelah pembayaran lunas. Untuk paket berdurasi **1 hari** (`duration_days <= 1`), member tidak perlu dibuatkan/dikirimkan kartu member.
3. Member membayar melalui metode yang tersedia pada Snap (misalnya QRIS atau Virtual Account Sandbox).
4. Edge Function `midtrans-webhook` (tanpa verifikasi JWT) menerima notifikasi, memeriksa `signature_key`, nominal, dan `order_id`, lalu memperbarui pembayaran dan membership secara idempoten.
5. Pemetaan status Midtrans:
   - `settlement`, atau `capture` dengan `fraud_status = accept` -> `paid` dan membership aktif.
   - `pending` -> tetap `pending` (menunggu).
   - `deny` -> `rejected` dan membership terkait menjadi `cancelled`.
   - `expire` / `cancel` -> `cancelled` dan membership terkait menjadi `cancelled`.
6. Tombol **"Verifikasi Lunas"** tidak ada untuk Midtrans; admin menggunakan tombol **"Cek Status"** untuk sinkronisasi status.

Server Key Midtrans hanya disimpan di Supabase Secrets, tidak boleh ada di aplikasi Flutter maupun Git. Tampilan sukses dari sisi member tidak cukup untuk mengaktifkan membership; status harus diverifikasi oleh backend.

### 5.8 QR Code Member

- Setiap member memiliki token QR unik dan acak.
- Token tidak boleh berupa nomor urut atau data pribadi yang mudah ditebak.
- QR Code ditampilkan di halaman Detail Member.
- Admin dapat menyimpan kartu untuk dicetak atau dilampirkan manual di WhatsApp, atau membagikannya lewat menu bagikan Android. Click-to-Chat hanya mengisi nomor dan teks, tidak melampirkan gambar.
- Token dapat dinonaktifkan dan dibuat ulang jika diperlukan.
- QR hanya menjadi identitas; izin check-in ditentukan oleh backend.

Kartu member memuat nama gym, nama member, kode member, paket, tanggal berlaku, status, dan QR Code.

### 5.9 QR Scanner dan Check-in

Admin memindai QR Code member melalui kamera HP.

Backend memeriksa:
- Token terdaftar dan aktif.
- Member tidak dinonaktifkan.
- Membership berstatus aktif dan belum melewati tanggal akhir.
- Pembayaran terkait telah lunas.
- Member belum check-in berhasil pada hari yang sama (maksimal satu kali per hari, WIB).

Jika valid, backend menyimpan catatan check-in. Jika tidak valid, aplikasi menampilkan alasan penolakan.

Data check-in:
- ID.
- Member ID.
- Waktu check-in.
- Status/hasil validasi.
- Admin yang melakukan scan.

### 5.10 Trainer dan Booking Trainer

Data trainer:
- ID.
- Nama.
- Nomor WhatsApp.
- Harga per sesi (Rp, wajib > 0).
- Deskripsi (opsional).
- Status aktif/nonaktif.

Admin dapat mengelola data trainer dan mencatat booking multi-tanggal. Dalam satu booking, admin dapat memilih beberapa tanggal (tidak harus berurutan, tidak boleh tanggal lampau) dengan jam mulai dan jam selesai yang sama. Harga per sesi trainer disalin ke booking dan total biaya (`jumlah hari × harga per sesi`) dihitung ulang di database melalui RPC.

Status booking:
- `pending`
- `approved`
- `rejected`
- `completed`
- `cancelled`

Status pembayaran booking (tunai saja):
- `unpaid` (`Belum Dibayar`)
- `paid` (`Lunas`, ditandai admin lewat tombol **Tandai Lunas** via RPC)

Aturan booking:
- Trainer tidak login ke aplikasi. Admin mengelola seluruh booking.
- Bentrok jadwal dicek per tanggal terhadap booking `pending` atau `approved` milik trainer yang sama. Jika ada satu tanggal bentrok, seluruh booking gagal dan menyebutkan tanggalnya.
- Booking berstatus `cancelled` atau `rejected` tidak boleh ditandai Lunas.
- Booking yang sudah `Lunas` tidak boleh dibatalkan atau ditolak (belum ada fitur refund).

### 5.11 WhatsApp Click-to-Chat

Aplikasi menyiapkan nomor dan teks pesan, lalu membuka WhatsApp. Admin memeriksa pesan dan menekan tombol kirim.

Template pesan:
- Informasi pendaftaran.
- Pengiriman kartu QR.
- Konfirmasi pembayaran.
- Pengingat masa berlaku.
- Informasi perpanjangan.
- Jadwal booking trainer.

Setiap pesan yang disiapkan dicatat pada tabel `notifications` (member, jenis pesan, isi, waktu dibuat). Catatan ini tidak menandakan pesan sudah terkirim.

Pengiriman pesan tidak otomatis pada versi awal. WhatsApp Click-to-Chat memerlukan admin untuk mengonfirmasi pengiriman.

### 5.12 Laporan

Laporan menampilkan:
- Pendapatan membership (transaksi `paid`) dan pendapatan trainer (booking `paid`) secara terpisah per periode (WIB).
- Jumlah transaksi berdasarkan status.
- Jumlah member baru.
- Jumlah member aktif dan kedaluwarsa.
- Jumlah check-in.
- Ringkasan paket membership.

Filter periode disediakan. Ekspor PDF menjadi fitur pendukung/tahap lanjutan.

---

## 6. Rancangan Database

Database menggunakan PostgreSQL pada Supabase.

| No. | Tabel | Fungsi |
|---:|---|---|
| 1 | `admins` | Profil admin yang terhubung ke Supabase Auth. |
| 2 | `members` | Data anggota dan token QR. |
| 3 | `membership_plans` | Data paket membership. |
| 4 | `memberships` | Periode membership setiap anggota. |
| 5 | `payments` | Catatan pembayaran dan verifikasi. |
| 6 | `trainers` | Data trainer. |
| 7 | `check_ins` | Riwayat check-in. |
| 8 | `trainer_bookings` | Jadwal booking trainer, harga salinan, total, dan status bayar. |
| 9 | `trainer_booking_dates` | Daftar tanggal sesi untuk setiap booking trainer. |
| 10 | `notifications` | Catatan pengingat/pesan yang disiapkan untuk member. |

### 6.1 Relasi

- `members` 1:N `memberships`.
- `membership_plans` 1:N `memberships`.
- `memberships` 1:N `payments`.
- `members` 1:N `check_ins`.
- `members` 1:N `trainer_bookings`.
- `trainers` 1:N `trainer_bookings`.
- `members` 1:N `notifications`.

### 6.2 Keamanan

- Supabase Auth digunakan untuk admin.
- RLS diaktifkan pada tabel yang dapat diakses aplikasi.
- Policy membatasi akses hanya kepada admin yang terautentikasi dan berwenang.
- Operasi sensitif seperti validasi QR/check-in dan integrasi Midtrans dijalankan melalui backend/RPC/Edge Function yang sesuai.
- `service_role` key dan Midtrans Server Key tidak boleh dimasukkan ke aplikasi Flutter.
- Token QR disimpan secara aman dan tidak mengandung informasi pribadi.

### 6.3 Struktur Kolom

Semua tabel memiliki `id uuid` (primary key) dan `created_at timestamptz`.

| Tabel | Kolom utama |
|---|---|
| `admins` | `auth_user_id uuid` unik, `name text` |
| `members` | `code text` unik, `name text`, `whatsapp text`, `gender text`, `address text` opsional, `qr_token text` unik, `qr_active boolean`, `is_active boolean` |
| `membership_plans` | `name text`, `duration_days int`, `price int`, `description text`, `is_active boolean` |
| `memberships` | `member_id uuid`, `plan_id uuid`, `start_date date` dan `end_date date` (kosong sampai lunas), `status text` |
| `payments` | `membership_id uuid`, `amount int`, `method text`, `status text`, `reference text`, `order_id text` unik, `payment_url text`, `midtrans_transaction_id text`, `payment_type text`, `reject_reason text`, `verified_at timestamptz`, `verified_by uuid` |
| `trainers` | `name text`, `whatsapp text`, `session_price int`, `description text`, `is_active boolean` |
| `check_ins` | `member_id uuid` (kosong jika QR tidak dikenal), `checked_in_at timestamptz`, `method text` (`qr` / `manual`), `result text`, `reason text`, `admin_id uuid` |
| `trainer_bookings` | `member_id uuid`, `trainer_id uuid`, `booking_date date` (tanggal pertama), `start_time time`, `end_time time`, `session_price int`, `total_amount int`, `payment_status text` (`unpaid`/`paid`), `paid_at timestamptz`, `paid_by uuid`, `notes text`, `status text` |
| `trainer_booking_dates` | `booking_id uuid`, `trainer_id uuid`, `booking_date date`, `start_time time`, `end_time time` |
| `notifications` | `member_id uuid`, `type text`, `message text` |

---

## 7. Kebutuhan Non-Fungsional

| No. | Kebutuhan | Deskripsi |
|---:|---|---|
| 1 | Platform | Android. |
| 2 | Framework | Flutter dan Dart. |
| 3 | Backend | Supabase. |
| 4 | Database | PostgreSQL. |
| 5 | Authentication | Supabase Auth untuk admin. |
| 6 | Keamanan | RLS dan validasi backend. |
| 7 | Antarmuka | Sederhana, konsisten, responsif, dan mudah digunakan. |
| 8 | Validasi | Input wajib, format nomor, nominal, dan tanggal divalidasi. |
| 9 | Kamera | Digunakan untuk pemindaian QR Code. |
| 10 | Koneksi | Internet diperlukan untuk sinkronisasi dan validasi data. |
| 11 | Persistensi | Data utama tersimpan di Supabase dan tetap tersedia setelah aplikasi ditutup. |
| 12 | WhatsApp | Menggunakan Click-to-Chat pada versi awal. |

---

### 7.1 Panduan Desain Antarmuka

- Tema gelap. Latar `#0B132B`, kartu `#1C2541`, permukaan sekunder `#3A506B`.
- Ikon dan sorotan `#5BC0DE`, tombol utama `#D97706`, aksen `#F4D6B0`.
- Kartu, tombol, dan input berwarna solid.
- Efek liquid glass hanya pada navigasi bawah, dengan tombol Scan menonjol di tengah.
- Status selalu ditampilkan dengan teks, tidak hanya warna.

---

## 8. Teknologi yang Digunakan

| Komponen | Teknologi |
|---|---|
| Mobile | Flutter |
| Bahasa | Dart |
| Backend/Database | Supabase / PostgreSQL |
| Authentication | Supabase Auth |
| Storage | Supabase Storage (jika menyimpan bukti pembayaran) |
| QR Generator | `qr_flutter` |
| QR Scanner | `mobile_scanner` |
| WhatsApp | Click-to-Chat / `url_launcher` |
| State Management | Riverpod |
| Routing | GoRouter |
| Grafik | FL Chart |
| Format tanggal/rupiah | `intl` |
| PDF | `pdf` dan `printing` (tahap lanjutan) |
| Payment Gateway | Midtrans Sandbox melalui Supabase Edge Function (fitur inti) |
| Version Control | Git dan GitHub |
| IDE | Antigravity |

---

## 9. Batasan Pengembangan

1. GymFlow hanya mengelola satu tempat gym.
2. Hanya admin/pengelola yang login ke aplikasi.
3. Member dan trainer tidak memiliki akun aplikasi pada versi ini.
4. Member menerima kartu QR dan informasi melalui WhatsApp.
5. Check-in dilakukan oleh admin dengan memindai QR Code member.
6. Pembayaran tunai dan non-tunai (Midtrans Sandbox) menjadi fitur inti.
7. Ekspor laporan PDF dikerjakan pada tahap lanjutan (Tahap 15).
8. WhatsApp menggunakan Click-to-Chat; admin tetap menekan tombol kirim.
9. Pengiriman WhatsApp otomatis melalui Business API belum termasuk versi awal.
10. Aplikasi membutuhkan internet untuk sinkronisasi dan validasi check-in.

---

## 10. Kriteria Keberhasilan dan Pengujian

| No. | Skenario | Kriteria keberhasilan |
|---:|---|---|
| 1 | Login admin | Admin dapat login dengan akun valid dan mendapat pesan jika gagal. |
| 2 | Logout | Session admin berakhir dan halaman internal tidak dapat dibuka tanpa login. |
| 3 | Tambah member | Data valid tersimpan di Supabase. |
| 4 | Edit member | Perubahan data tersimpan dan tampil kembali. |
| 5 | Validasi member | Input wajib dan format nomor WhatsApp diperiksa. |
| 6 | Paket membership | Admin dapat menambah, mengubah, dan menonaktifkan paket. |
| 7 | Membership | Membership dibuat dengan paket dan tanggal yang benar. |
| 8 | Pembayaran | Admin dapat mencatat dan memverifikasi pembayaran manual. |
| 9 | QR Code | Setiap member memperoleh token QR unik. |
| 10 | Scan QR valid | QR valid dengan membership aktif menghasilkan check-in. |
| 11 | Membership kedaluwarsa | Check-in ditolak jika masa membership berakhir. |
| 12 | QR tidak valid | Token tidak dikenal atau dinonaktifkan ditolak. |
| 13 | Scan berulang | Check-in berhasil kedua pada hari yang sama ditolak. |
| 14 | Riwayat check-in | Kunjungan tersimpan dan dapat dilihat admin. |
| 15 | WhatsApp | WhatsApp terbuka dengan nomor dan pesan yang sesuai. |
| 16 | Trainer/booking | Admin dapat mengelola data trainer dan booking. |
| 17 | Laporan | Ringkasan sesuai dengan data pembayaran dan kunjungan. |
| 18 | Persistensi | Data tetap tersedia setelah aplikasi ditutup dan dibuka kembali. |
| 19 | Akses data | Pengguna tanpa session admin tidak dapat mengakses data terlindungi. |

---

## 11. Tahapan Implementasi

| Tahap | Aktivitas |
|---:|---|
| 1 | Menyiapkan project Flutter dan Supabase. |
| 2 | Membuat tabel, relasi, dan RLS. |
| 3 | Membuat login dan logout admin. |
| 4 | Membuat navigasi dan dashboard. |
| 5 | Mengimplementasikan CRUD member. |
| 6 | Mengimplementasikan paket dan membership. |
| 7A | Mengimplementasikan pembayaran tunai dan verifikasi via RPC. |
| 7B | Mengimplementasikan pembayaran non-tunai Midtrans Sandbox (`create-payment`, `midtrans-webhook`, Cek Status). |
| 8 | Membuat QR Code dan kartu member. |
| 9 | Mengimplementasikan scan QR dan check-in backend. |
| 10 | Membuat riwayat check-in. |
| 11 | Mengimplementasikan data trainer dan booking. |
| 12 | Mengintegrasikan WhatsApp Click-to-Chat. |
| 13 | Membuat laporan dan grafik. |
| 14 | Melakukan pengujian, perbaikan, dan dokumentasi. |
| 15 | (Opsional) Ekspor laporan PDF dan Excel (.xlsx) sesuai periode yang dipilih. |

---

## 12. Penutup

GymFlow merupakan aplikasi manajemen gym berbasis Android yang dirancang untuk membantu pengelola mengelola operasional satu tempat gym. Aplikasi memiliki 14 halaman utama dengan navigasi lima menu, mencakup autentikasi admin, dashboard, pengelolaan member, paket dan membership, transaksi, QR check-in, trainer, booking, serta laporan.

Member tidak perlu memasang aplikasi. Pengelola berkomunikasi dengan member melalui WhatsApp dan menggunakan QR Code sebagai identitas untuk proses check-in. Pengembangan diprioritaskan pada fitur inti yang mendukung kebutuhan AAS, sedangkan payment gateway Midtrans dan ekspor PDF dapat dikembangkan setelah fungsi utama berjalan stabil.

Dokumen ini menjadi acuan desain UI/UX, perancangan database, implementasi Flutter dan Supabase, serta pengujian aplikasi GymFlow.

---

## 13. Keputusan Klarifikasi Desain dan Fungsional

Keputusan berikut melengkapi dan menyelaraskan PRD 3.1 dengan acuan desain UI:

1. **Pembayaran (Tunai & Midtrans Sandbox):** Metode pembayaran hanya **Tunai** dan **Non-tunai (Midtrans Sandbox)**. Transfer manual, unggah bukti, dan kolom `proof_path` dihapus. Tunai diverifikasi admin lewat tombol **"Verifikasi Lunas"** (via RPC satu transaksi database). Midtrans menggunakan Edge Function `create-payment` (admin login, `order_id` unik, harga dari database), `midtrans-webhook` (tanpa JWT, cek `signature_key`, nominal, `order_id`, idempoten), dan tombol **"Cek Status"** di aplikasi (tanpa "Verifikasi Lunas").
2. **Logout dan Ikon Lonceng Dashboard:**
   - Tap avatar admin di Dashboard membuka menu berisi nama admin, email, dan tombol **Logout** dengan dialog konfirmasi.
   - Ikon lonceng membuka halaman **"Perlu Tindakan"** yang menampilkan pembayaran berstatus `pending` dan membership yang berakhir dalam 7 hari. Badge menunjukkan jumlah keduanya dan disembunyikan jika bernilai nol (bukan push notification).
3. **Aksi Cepat Dashboard:** Berisi 4 tombol: **Tambah Member**, **Bayar**, **Booking**, dan **Riwayat**, dengan padding bawah yang cukup agar seluruh tombol terlihat penuh di atas navigasi bawah (*liquid glass*).
4. **Filter dan Penolakan Transaksi:** Filter status pada halaman Transaksi terdiri dari **Semua**, **Menunggu**, **Lunas**, **Ditolak**, dan **Dibatalkan** (chip dapat digeser ke samping). Penolakan transaksi wajib disertai alasan (`reject_reason`). Transaksi berstatus `rejected` atau `cancelled` membuat membership terkait berstatus `cancelled`.
5. **Tombol Unduh Laporan:** Disembunyikan sampai Tahap 15, lalu diimplementasikan sebagai ekspor PDF sesuai periode yang dipilih.
6. **Setup Supabase:** Disiapkan `supabase/01_schema.sql`, `02_rls.sql`, `03_functions_rpc.sql`, dan `04_seed.sql` (paket sesuai PRD). RLS aktif di semua tabel dan bucket, hanya untuk user yang terdaftar di `admins`. Verifikasi pembayaran dan check-in dijalankan lewat RPC dalam satu transaksi database. Disertakan file contoh konfigurasi tanpa key asli serta panduan urutan menjalankan SQL dan membuat akun admin.
7. **Navigasi Tab Transaksi:** Menu `Transaksi` memiliki tab atas **Transaksi**, **Membership**, dan **Paket** dengan gaya yang sama seperti menu `Scan`. Halaman yang tampil pertama adalah **Transaksi**, dan posisi tab tersimpan saat berpindah menu bottom navigation.
8. **Avatar & Gambar Paket:** Tanpa upload foto dan tanpa kolom foto baru di database. Member, trainer, dan admin menggunakan avatar inisial berwarna. Kartu paket membership menggunakan gambar lokal di `assets/images/` dengan satu gambar default untuk paket baru.
9. **Check-in Manual, Lupa Kata Sandi, & Shift Trainer:**
   - **Input ID Manual** di halaman Scan tetap tersedia menggunakan kode member (mis. `GF-0001`), divalidasi lewat RPC yang sama dengan scan QR, dan dicatat pada kolom `method` di `check_ins` (`qr` / `manual`). Sistem menampilkan nama member untuk dikonfirmasi admin sebelum check-in disimpan.
   - Tautan **Lupa kata sandi** pada halaman Login dihapus; reset password dilakukan melalui dashboard Supabase.
   - Jam shift trainer pada halaman Data Trainer dihilangkan.
10. **Info Gym Dashboard:** Nama dan alamat gym diambil dari file konfigurasi lokal. Badge *"Buka"* dan teks *"83% dari target bulanan"* dihapus karena tidak ada data pendukungnya.
