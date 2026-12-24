/// Utilitas validasi dan normalisasi nomor WhatsApp ke format internasional (62...).
class WhatsAppHelper {
  WhatsAppHelper._();

  /// Mengubah input nomor lokal (08..., +628..., 628...) menjadi digit `628...`.
  /// Mengembalikan null jika format tidak valid.
  static String? normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;

    String normalized;
    if (digits.startsWith('0')) {
      normalized = '62${digits.substring(1)}';
    } else if (digits.startsWith('62')) {
      normalized = digits;
    } else if (digits.startsWith('8')) {
      normalized = '62$digits';
    } else {
      return null;
    }

    if (normalized.length < 10 || normalized.length > 15) {
      return null;
    }
    return normalized;
  }

  static Uri buildClickToChatUri({
    required String phone,
    required String message,
  }) {
    final normalized = normalizePhone(phone) ?? phone;
    return Uri.https('wa.me', '/$normalized', {'text': message});
  }
}
