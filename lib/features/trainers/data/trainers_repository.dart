import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/whatsapp_helper.dart';
import 'trainer_models.dart';

/// Repository CRUD data trainer dan booking trainer di Supabase.
class TrainersRepository {
  TrainersRepository(this._client);

  final SupabaseClient _client;

  Future<List<TrainerModel>> fetchTrainers() async {
    final trainerRows = await _client
        .from('trainers')
        .select('id, name, whatsapp, specialization, description, is_active')
        .order('name', ascending: true);

    final bookingRows = await _client
        .from('trainer_bookings')
        .select('trainer_id, member_id, status')
        .inFilter('status', ['pending', 'approved']);

    final clientsByTrainer = <String, Set<String>>{};
    for (final b in List<Map<String, dynamic>>.from(bookingRows as List)) {
      final tid = b['trainer_id'] as String;
      final mid = b['member_id'] as String;
      clientsByTrainer.putIfAbsent(tid, () => <String>{}).add(mid);
    }

    return List<Map<String, dynamic>>.from(trainerRows as List).map((row) {
      final id = row['id'] as String;
      return TrainerModel(
        id: id,
        name: row['name'] as String,
        whatsapp: row['whatsapp'] as String,
        specialization: row['specialization'] as String,
        description: row['description'] as String?,
        isActive: (row['is_active'] as bool?) ?? true,
        activeClientCount: clientsByTrainer[id]?.length ?? 0,
      );
    }).toList();
  }

  Future<void> createTrainer({
    required String name,
    required String whatsapp,
    required String specialization,
    String? description,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp trainer tidak valid.');
    }
    await _client.from('trainers').insert({
      'name': name.trim(),
      'whatsapp': normalizedPhone,
      'specialization': specialization.trim(),
      'description': (description ?? '').trim().isEmpty
          ? null
          : description!.trim(),
    });
  }

  Future<void> updateTrainer({
    required String id,
    required String name,
    required String whatsapp,
    required String specialization,
    String? description,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp trainer tidak valid.');
    }
    await _client
        .from('trainers')
        .update({
          'name': name.trim(),
          'whatsapp': normalizedPhone,
          'specialization': specialization.trim(),
          'description': (description ?? '').trim().isEmpty
              ? null
              : description!.trim(),
        })
        .eq('id', id);
  }

  Future<void> setTrainerActive(String id, bool isActive) async {
    await _client
        .from('trainers')
        .update({'is_active': isActive})
        .eq('id', id);
  }

  Future<List<TrainerBookingModel>> fetchBookings() async {
    final rows = await _client
        .from('trainer_bookings')
        .select(
          'id, member_id, trainer_id, booking_date, start_time, end_time, notes, status, '
          'members(name, code, whatsapp), trainers(name)',
        )
        .order('booking_date', ascending: true)
        .order('start_time', ascending: true);

    return List<Map<String, dynamic>>.from(rows as List).map((row) {
      final member = row['members'] as Map<String, dynamic>?;
      final trainer = row['trainers'] as Map<String, dynamic>?;
      return TrainerBookingModel(
        id: row['id'] as String,
        memberId: row['member_id'] as String,
        memberName: (member?['name'] as String?) ?? 'Member',
        memberCode: (member?['code'] as String?) ?? '-',
        memberWhatsapp: (member?['whatsapp'] as String?) ?? '',
        trainerId: row['trainer_id'] as String,
        trainerName: (trainer?['name'] as String?) ?? 'Trainer',
        bookingDate: DateTime.parse(row['booking_date'] as String),
        startTime: row['start_time'] as String,
        endTime: row['end_time'] as String,
        notes: row['notes'] as String?,
        status: (row['status'] as String?) ?? 'pending',
      );
    }).toList();
  }

  Future<void> createBooking({
    required String memberId,
    required String trainerId,
    required DateTime bookingDate,
    required String startTime,
    required String endTime,
    String? notes,
  }) async {
    final dateStr =
        '${bookingDate.year.toString().padLeft(4, '0')}-'
        '${bookingDate.month.toString().padLeft(2, '0')}-'
        '${bookingDate.day.toString().padLeft(2, '0')}';

    await _client.from('trainer_bookings').insert({
      'member_id': memberId,
      'trainer_id': trainerId,
      'booking_date': dateStr,
      'start_time': startTime,
      'end_time': endTime,
      'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
      'status': 'pending',
    });
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _client
        .from('trainer_bookings')
        .update({'status': status})
        .eq('id', bookingId);
  }
}
