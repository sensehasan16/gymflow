import 'package:supabase_flutter/supabase_flutter.dart';

import 'payment_models.dart';

/// Repository transaksi pembayaran tunai & Midtrans Sandbox.
class PaymentsRepository {
  PaymentsRepository(this._client);

  final SupabaseClient _client;

  static const _selectQuery =
      'id, membership_id, amount, method, status, reference, order_id, payment_url, '
      'midtrans_transaction_id, payment_type, reject_reason, verified_at, created_at, '
      'admins(name), '
      'memberships(id, member_id, members(id, name, code, whatsapp), membership_plans(name))';

  Future<List<PaymentRecord>> fetchPayments() async {
    final rows = await _client
        .from('payments')
        .select(_selectQuery)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows as List)
        .map(_mapRow)
        .toList();
  }

  Future<PaymentRecord> fetchPaymentDetail(String paymentId) async {
    final row = await _client
        .from('payments')
        .select(_selectQuery)
        .eq('id', paymentId)
        .single();

    return _mapRow(row);
  }

  /// Verifikasi / tolak / batalkan pembayaran tunai melalui RPC dalam satu transaksi DB.
  Future<void> verifyCashPayment({
    required String paymentId,
    required String action,
    String? rejectReason,
  }) async {
    await _client.rpc(
      'verify_cash_payment',
      params: {
        'p_payment_id': paymentId,
        'p_action': action,
        'p_reject_reason': rejectReason,
      },
    );
  }

  /// Memanggil Edge Function `create-payment` untuk membuat transaksi Midtrans Snap.
  Future<Map<String, dynamic>> createMidtransPayment(String paymentId) async {
    final response = await _client.functions.invoke(
      'create-payment',
      body: {'payment_id': paymentId},
    );
    if (response.status >= 400) {
      throw Exception('Gagal membuat pembayaran Midtrans (${response.status}).');
    }
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Memanggil Edge Function `check-payment-status` untuk sinkronisasi status Midtrans.
  Future<Map<String, dynamic>> checkMidtransStatus(String paymentId) async {
    final response = await _client.functions.invoke(
      'check-payment-status',
      body: {'payment_id': paymentId},
    );
    if (response.status >= 400) {
      throw Exception('Gagal mengecek status Midtrans (${response.status}).');
    }
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Mencatat pesan WhatsApp yang disiapkan ke tabel `notifications` (PRD 5.11).
  Future<void> logPreparedNotification({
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

  PaymentRecord _mapRow(Map<String, dynamic> row) {
    final membership = row['memberships'] as Map<String, dynamic>?;
    final member = membership?['members'] as Map<String, dynamic>?;
    final plan = membership?['membership_plans'] as Map<String, dynamic>?;
    final admin = row['admins'] as Map<String, dynamic>?;

    return PaymentRecord(
      id: row['id'] as String,
      membershipId: row['membership_id'] as String,
      memberId: (member?['id'] as String?) ?? '',
      memberName: (member?['name'] as String?) ?? 'Member',
      memberCode: (member?['code'] as String?) ?? '-',
      memberWhatsapp: (member?['whatsapp'] as String?) ?? '',
      planName: (plan?['name'] as String?) ?? '-',
      amount: (row['amount'] as num?)?.toInt() ?? 0,
      method: (row['method'] as String?) ?? 'cash',
      status: (row['status'] as String?) ?? 'pending',
      reference: row['reference'] as String?,
      orderId: row['order_id'] as String?,
      paymentUrl: row['payment_url'] as String?,
      midtransTransactionId: row['midtrans_transaction_id'] as String?,
      paymentType: row['payment_type'] as String?,
      rejectReason: row['reject_reason'] as String?,
      verifiedAt: row['verified_at'] != null
          ? DateTime.tryParse(row['verified_at'] as String)
          : null,
      verifiedByName: admin?['name'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}
