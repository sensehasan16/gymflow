/// Konfigurasi informasi lokal untuk tempat gym.
/// Nilai aktif diperbarui dari [GymSettingsNotifier] sehingga Dashboard,
/// Kartu Member Digital, dan Laporan PDF/Excel selalu konsisten.
class GymConfig {
  GymConfig._();

  static const String defaultGymName = 'GymFlow Arena — Sudirman';
  static const String defaultGymAddress =
      'Jl. Jend. Sudirman Kav. 45, Jakarta Selatan';

  static String gymName = defaultGymName;
  static String gymAddress = defaultGymAddress;

  static void apply({required String name, required String address}) {
    final trimmedName = name.trim();
    final trimmedAddress = address.trim();
    gymName = trimmedName.isNotEmpty ? trimmedName : defaultGymName;
    gymAddress = trimmedAddress.isNotEmpty ? trimmedAddress : defaultGymAddress;
  }
}
