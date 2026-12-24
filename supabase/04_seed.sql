-- ============================================================================
-- GymFlow - 04_seed.sql
-- Data awal paket membership sesuai PRD bagian 5.4.
-- Aman dijalankan berulang kali (tidak menduplikasi paket yang sudah ada).
-- ============================================================================

insert into public.membership_plans (name, duration_days, price, description, is_active)
select v.name, v.duration_days, v.price, v.description, true
from (
  values
    ('Harian', 1, 25000, 'Akses gym seharian'),
    ('Mingguan', 7, 100000, 'Akses penuh alat gym selama 7 hari'),
    ('Bulanan', 30, 250000, 'Akses penuh alat gym & fasilitas selama 30 hari'),
    ('3 Bulan', 90, 650000, 'Akses gym & kelas kardio selama 90 hari'),
    ('Tahunan', 365, 2400000, 'Semua fasilitas gym selama 365 hari')
) as v(name, duration_days, price, description)
where not exists (
  select 1 from public.membership_plans mp where mp.name = v.name
);
