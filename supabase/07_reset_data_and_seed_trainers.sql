-- ============================================================================
-- GymFlow - 07_reset_data_and_seed_trainers.sql
-- Mengosongkan seluruh data member, transaksi, membership, check-in, notifikasi,
-- dan booking trainer (tanpa menghapus akun admin & paket membership),
-- me-reset urutan kode member kembali ke GF-0001, serta mengisi 5 data trainer awal.
-- Jalankan di Supabase Dashboard -> SQL Editor.
-- ============================================================================

begin;

-- 1. Kosongkan tabel transaksi, riwayat, booking, dan member sesuai urutan relasi FK
delete from public.trainer_booking_dates;
delete from public.trainer_bookings;
delete from public.payments;
delete from public.memberships;
delete from public.check_ins;
delete from public.notifications;
delete from public.members;

-- 2. Kosongkan trainer lama agar jumlah trainer tepat 5
delete from public.trainers;

-- 3. Reset nomor urut kode member agar member baru berikutnya mulai dari GF-0001
alter sequence public.member_code_seq restart with 1;

-- 4. Isi 5 data trainer awal
insert into public.trainers (
  name,
  whatsapp,
  specialization,
  session_price,
  description,
  is_active
)
values
  (
    'Coach Rizky Pratama',
    '6281200000101',
    '',
    150000,
    'Pelatih latihan beban, pembentukan otot, dan koreksi postur tubuh.',
    true
  ),
  (
    'Coach Nadia Kusuma',
    '6281200000102',
    '',
    140000,
    'Pelatih penurunan berat badan, kardio fungsional, dan kebugaran umum.',
    true
  ),
  (
    'Coach Dimas Saputra',
    '6281200000103',
    '',
    175000,
    'Pelatih strength & conditioning serta peningkatan daya tahan fisik.',
    true
  ),
  (
    'Coach Sinta Maharani',
    '6281200000104',
    '',
    130000,
    'Pelatih mobilitas, fleksibilitas, penguatan core, dan kebugaran pemula.',
    true
  ),
  (
    'Coach Hendra Wijaya',
    '6281200000105',
    '',
    160000,
    'Pelatih program fat loss intensif, HIIT, dan pendampingan latihan rutin.',
    true
  );

commit;
