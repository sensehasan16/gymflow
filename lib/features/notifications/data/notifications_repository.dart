import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository untuk mencatat pesan WhatsApp yang disiapkan ke tabel `notifications`.
class NotificationsRepository {
  NotificationsRepository(this._client);

  final SupabaseClient _client;

  Future<void> logPreparedMessage({
    required String memberId,
    required String type,
    required String message,
  }) async {
    await _client.from('notifications').insert({
      'member_id': memberId,
      'type': type,
      'message': message,
    });
  }
}

/// Template pesan WhatsApp resmi GymFlow (PRD 5.11).
enum WhatsAppTemplateType {
  registration('registration', 'Pendaftaran'),
  memberCard('member_card', 'Kartu QR'),
  paymentConfirmation('payment_confirmation', 'Konfirmasi Bayar'),
  expiryReminder('expiry_reminder', 'Pengingat Habis'),
  renewal('renewal', 'Perpanjangan'),
  trainerBooking('trainer_booking', 'Booking Trainer');

  const WhatsAppTemplateType(this.dbType, this.label);

  final String dbType;
  final String label;
}
