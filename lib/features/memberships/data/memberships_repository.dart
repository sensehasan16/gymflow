import 'package:supabase_flutter/supabase_flutter.dart';

import 'membership_models.dart';

/// Repository pengelolaan membership & pembuatan transaksi pembayaran.
class MembershipsRepository {
  MembershipsRepository(this._client);

  final SupabaseClient _client;

  Future<List<MembershipRecord>> fetchMemberships() async {
    final rows = await _client
        .from('memberships')
        .select(
          'id, member_id, plan_id, start_date, end_date, status, created_at, '
          'members(name, code), membership_plans(name, duration_days, price)',
        )
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows as List).map((row) {
      final member = row['members'] as Map<String, dynamic>?;
      final plan = row['membership_plans'] as Map<String, dynamic>?;
      return MembershipRecord(
        id: row['id'] as String,
        memberId: row['member_id'] as String,
        memberName: (member?['name'] as String?) ?? 'Member',
        memberCode: (member?['code'] as String?) ?? '-',
        planId: row['plan_id'] as String,
        planName: (plan?['name'] as String?) ?? '-',
        durationDays: (plan?['duration_days'] as num?)?.toInt() ?? 0,
        planPrice: (plan?['price'] as num?)?.toInt() ?? 0,
        startDate: row['start_date'] != null
            ? DateTime.tryParse(row['start_date'] as String)
            : null,
        endDate: row['end_date'] != null
            ? DateTime.tryParse(row['end_date'] as String)
            : null,
        status: (row['status'] as String?) ?? 'pending_payment',
        createdAt: DateTime.parse(row['created_at'] as String),
      );
    }).toList();
  }

  /// Membuat membership `pending_payment` dan transaksi `payments` berstatus `pending`.
  /// Harga diambil dari database `membership_plans.price`.
  /// Member yang masih memiliki membership aktif atau menunggu pembayaran tidak dapat memilih paket lain.
  Future<CreateMembershipResult> createMembershipWithPayment({
    required String memberId,
    required String planId,
    required String method,
    String? reference,
  }) async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayWibStr = DateTime(
      nowWib.year,
      nowWib.month,
      nowWib.day,
    ).toIso8601String().split('T').first;

    final existingRows = await _client
        .from('memberships')
        .select('id, status, end_date')
        .eq('member_id', memberId)
        .inFilter('status', ['active', 'pending_payment']);

    for (final row in List<Map<String, dynamic>>.from(existingRows as List)) {
      final status = row['status'] as String?;
      final endDateStr = row['end_date'] as String?;
      if (status == 'pending_payment') {
        throw Exception(
          'Member masih memiliki transaksi yang menunggu pembayaran.',
        );
      }
      if (status == 'active' &&
          endDateStr != null &&
          endDateStr.compareTo(todayWibStr) >= 0) {
        throw Exception(
          'Member sudah memiliki paket aktif. Tidak dapat memiliki 2 paket sekaligus.',
        );
      }
    }

    final planRow = await _client
        .from('membership_plans')
        .select('price, is_active')
        .eq('id', planId)
        .single();

    final dbPrice = (planRow['price'] as num).toInt();

    final membershipRow = await _client
        .from('memberships')
        .insert({
          'member_id': memberId,
          'plan_id': planId,
          'status': 'pending_payment',
        })
        .select('id')
        .single();

    final membershipId = membershipRow['id'] as String;

    final paymentRow = await _client
        .from('payments')
        .insert({
          'membership_id': membershipId,
          'amount': dbPrice,
          'method': method,
          'status': 'pending',
          'reference': (reference ?? '').trim().isEmpty
              ? null
              : reference!.trim(),
        })
        .select('id')
        .single();

    final paymentId = paymentRow['id'] as String;
    String? midtransWarning;

    if (method == 'midtrans') {
      try {
        final fnRes = await _client.functions.invoke(
          'create-payment',
          body: {'payment_id': paymentId},
        );
        if (fnRes.status >= 400) {
          midtransWarning =
              'Transaksi tercatat, tetapi halaman Midtrans gagal dibuat. Tekan Buat Pembayaran di Detail Transaksi.';
        }
      } catch (_) {
        midtransWarning =
            'Transaksi tercatat, tetapi Edge Function create-payment belum merespons. Coba lagi di Detail Transaksi.';
      }
    }

    return CreateMembershipResult(
      membershipId: membershipId,
      paymentId: paymentId,
      midtransWarning: midtransWarning,
    );
  }
}
