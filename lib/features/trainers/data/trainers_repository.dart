import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/whatsapp_helper.dart';
import 'trainer_models.dart';

/// Hasil pembuatan booking trainer baru.
class CreatedBookingResult {
  const CreatedBookingResult({
    this.bookingId,
    this.midtransWarning,
  });

  final String? bookingId;
  final String? midtransWarning;
}

/// Repository CRUD data trainer dan booking trainer multi-tanggal (Tunai & Midtrans) di Supabase.
class TrainersRepository {
  TrainersRepository(this._client);

  final SupabaseClient _client;

  static const _bookingSelect =
      'id, member_id, trainer_id, booking_date, start_time, end_time, notes, status, '
      'session_price, total_amount, payment_status, payment_method, order_id, payment_url, '
      'midtrans_transaction_id, payment_type, paid_at, '
      'members(name, code, whatsapp), trainers(name), '
      'trainer_booking_dates(booking_date)';

  static const _legacyBookingSelect =
      'id, member_id, trainer_id, booking_date, start_time, end_time, notes, status, '
      'session_price, total_amount, payment_status, paid_at, '
      'members(name, code, whatsapp), trainers(name), '
      'trainer_booking_dates(booking_date)';

  Future<List<TrainerModel>> fetchTrainers() async {
    final trainerRows = await _client
        .from('trainers')
        .select(
          'id, name, whatsapp, session_price, description, is_active',
        )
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
        sessionPrice: (row['session_price'] as num?)?.toInt() ?? 0,
        description: row['description'] as String?,
        isActive: (row['is_active'] as bool?) ?? true,
        activeClientCount: clientsByTrainer[id]?.length ?? 0,
      );
    }).toList();
  }

  Future<void> createTrainer({
    required String name,
    required String whatsapp,
    required int sessionPrice,
    String? description,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp trainer tidak valid.');
    }
    if (sessionPrice <= 0) {
      throw const FormatException('Harga per sesi harus lebih dari 0.');
    }
    await _client.from('trainers').insert({
      'name': name.trim(),
      'whatsapp': normalizedPhone,
      'specialization': '',
      'session_price': sessionPrice,
      'description': (description ?? '').trim().isEmpty
          ? null
          : description!.trim(),
    });
  }

  Future<void> updateTrainer({
    required String id,
    required String name,
    required String whatsapp,
    required int sessionPrice,
    String? description,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp trainer tidak valid.');
    }
    if (sessionPrice <= 0) {
      throw const FormatException('Harga per sesi harus lebih dari 0.');
    }
    await _client
        .from('trainers')
        .update({
          'name': name.trim(),
          'whatsapp': normalizedPhone,
          'session_price': sessionPrice,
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
    try {
      final rows = await _client
          .from('trainer_bookings')
          .select(_bookingSelect)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(rows as List)
          .map(_mapBooking)
          .toList();
    } on PostgrestException catch (e) {
      if (e.code == '42703') {
        final rows = await _client
            .from('trainer_bookings')
            .select(_legacyBookingSelect)
            .order('created_at', ascending: false);
        return List<Map<String, dynamic>>.from(rows as List)
            .map(_mapBooking)
            .toList();
      }
      rethrow;
    }
  }

  Future<TrainerBookingModel> fetchBookingDetail(String bookingId) async {
    try {
      final row = await _client
          .from('trainer_bookings')
          .select(_bookingSelect)
          .eq('id', bookingId)
          .single();

      return _mapBooking(row);
    } on PostgrestException catch (e) {
      if (e.code == '42703') {
        final row = await _client
            .from('trainer_bookings')
            .select(_legacyBookingSelect)
            .eq('id', bookingId)
            .single();
        return _mapBooking(row);
      }
      rethrow;
    }
  }

  /// Membuat booking multi-tanggal dalam satu transaksi lewat RPC `create_trainer_booking`.
  Future<CreatedBookingResult> createBookingMultiDate({
    required String memberId,
    required String trainerId,
    required List<DateTime> dates,
    required String startTime,
    required String endTime,
    String paymentMethod = 'cash',
    String? notes,
  }) async {
    final formattedDates = dates
        .map(
          (d) =>
              '${d.year.toString().padLeft(4, '0')}-'
              '${d.month.toString().padLeft(2, '0')}-'
              '${d.day.toString().padLeft(2, '0')}',
        )
        .toSet()
        .toList()
      ..sort();

    final cleanNotes = (notes ?? '').trim().isEmpty ? null : notes!.trim();

    dynamic rpcRes;
    try {
      rpcRes = await _client.rpc(
        'create_trainer_booking',
        params: {
          'p_member_id': memberId,
          'p_trainer_id': trainerId,
          'p_dates': formattedDates,
          'p_start_time': startTime,
          'p_end_time': endTime,
          'p_notes': cleanNotes,
          'p_payment_method': paymentMethod,
        },
      );
    } on PostgrestException catch (e) {
      // Jika migrasi 08_trainer_booking_midtrans.sql belum dijalankan
      if (e.code == 'PGRST202') {
        if (paymentMethod == 'midtrans') {
          throw Exception(
            'Jalankan supabase/08_trainer_booking_midtrans.sql di Supabase SQL Editor terlebih dahulu untuk mengaktifkan Midtrans pada Booking Trainer.',
          );
        }
        rpcRes = await _client.rpc(
          'create_trainer_booking',
          params: {
            'p_member_id': memberId,
            'p_trainer_id': trainerId,
            'p_dates': formattedDates,
            'p_start_time': startTime,
            'p_end_time': endTime,
            'p_notes': cleanNotes,
          },
        );
      } else {
        rethrow;
      }
    }

    String? bookingId;
    if (rpcRes is Map) {
      bookingId = rpcRes['booking_id']?.toString();
    }

    String? midtransWarning;
    if (paymentMethod == 'midtrans' && bookingId != null) {
      try {
        await createBookingMidtransPayment(bookingId);
      } catch (_) {
        midtransWarning =
            'Booking tersimpan. Tekan "Buat & Buka Pembayaran Midtrans" pada halaman detail booking.';
      }
    }

    return CreatedBookingResult(
      bookingId: bookingId,
      midtransWarning: midtransWarning,
    );
  }

  /// Menandai booking tunai sebagai Lunas melalui RPC `mark_trainer_booking_paid`.
  Future<void> markBookingPaid(String bookingId) async {
    await _client.rpc(
      'mark_trainer_booking_paid',
      params: {'p_booking_id': bookingId},
    );
  }

  /// Memanggil Edge Function `create-payment` dengan `booking_id` untuk Snap Midtrans.
  Future<Map<String, dynamic>> createBookingMidtransPayment(
    String bookingId,
  ) async {
    final response = await _client.functions.invoke(
      'create-payment',
      body: {'booking_id': bookingId},
    );
    if (response.status >= 400) {
      throw Exception(
        'Gagal membuat pembayaran Midtrans booking (${response.status}).',
      );
    }
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Memanggil Edge Function `check-payment-status` dengan `booking_id`.
  Future<Map<String, dynamic>> checkBookingMidtransStatus(
    String bookingId,
  ) async {
    final response = await _client.functions.invoke(
      'check-payment-status',
      body: {'booking_id': bookingId},
    );
    if (response.status >= 400) {
      throw Exception(
        'Gagal mengecek status Midtrans booking (${response.status}).',
      );
    }
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _client
        .from('trainer_bookings')
        .update({'status': status})
        .eq('id', bookingId);
  }

  TrainerBookingModel _mapBooking(Map<String, dynamic> row) {
    final member = row['members'] as Map<String, dynamic>?;
    final trainer = row['trainers'] as Map<String, dynamic>?;
    final rawDates = List<Map<String, dynamic>>.from(
      (row['trainer_booking_dates'] as List?) ?? const [],
    );

    final dates = <DateTime>[];
    for (final d in rawDates) {
      final parsed = DateTime.tryParse(d['booking_date'] as String);
      if (parsed != null) {
        dates.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    if (dates.isEmpty && row['booking_date'] != null) {
      final fallback = DateTime.tryParse(row['booking_date'] as String);
      if (fallback != null) {
        dates.add(DateTime(fallback.year, fallback.month, fallback.day));
      }
    }
    dates.sort();

    return TrainerBookingModel(
      id: row['id'] as String,
      memberId: row['member_id'] as String,
      memberName: (member?['name'] as String?) ?? 'Member',
      memberCode: (member?['code'] as String?) ?? '-',
      memberWhatsapp: (member?['whatsapp'] as String?) ?? '',
      trainerId: row['trainer_id'] as String,
      trainerName: (trainer?['name'] as String?) ?? 'Trainer',
      dates: dates,
      startTime: row['start_time'] as String,
      endTime: row['end_time'] as String,
      sessionPrice: (row['session_price'] as num?)?.toInt(),
      totalAmount: (row['total_amount'] as num?)?.toInt(),
      paymentStatus: (row['payment_status'] as String?) ?? 'unpaid',
      paymentMethod: (row['payment_method'] as String?) ?? 'cash',
      orderId: row['order_id'] as String?,
      paymentUrl: row['payment_url'] as String?,
      midtransTransactionId: row['midtrans_transaction_id'] as String?,
      paymentType: row['payment_type'] as String?,
      paidAt: row['paid_at'] != null
          ? DateTime.tryParse(row['paid_at'] as String)
          : null,
      notes: row['notes'] as String?,
      status: (row['status'] as String?) ?? 'pending',
    );
  }
}
