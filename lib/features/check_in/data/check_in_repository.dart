import 'package:supabase_flutter/supabase_flutter.dart';

import 'check_in_models.dart';

/// Repository check-in berbasis RPC database (`perform_check_in`) dan riwayat `check_ins`.
class CheckInRepository {
  CheckInRepository(this._client);

  final SupabaseClient _client;

  Future<ManualMemberLookup?> lookupMemberByCode(String code) async {
    final cleaned = code.trim();
    if (cleaned.isEmpty) return null;

    final row = await _client
        .from('members')
        .select('id, code, name')
        .ilike('code', cleaned)
        .maybeSingle();

    if (row == null) return null;
    return ManualMemberLookup(
      id: row['id'] as String,
      code: row['code'] as String,
      name: row['name'] as String,
    );
  }

  Future<CheckInResult> performCheckIn({
    required String identifier,
    required String method,
  }) async {
    final response = await _client.rpc(
      'perform_check_in',
      params: {
        'p_identifier': identifier.trim(),
        'p_method': method,
      },
    );

    final map = Map<String, dynamic>.from(response as Map);
    return CheckInResult.fromRpc(map, fallbackMethod: method);
  }

  Future<List<CheckInHistoryItem>> fetchHistory({
    required String filter,
  }) async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayStartUtc = DateTime.utc(
      nowWib.year,
      nowWib.month,
      nowWib.day,
    ).subtract(const Duration(hours: 7));

    late final DateTime startUtc;
    DateTime? endUtc;

    switch (filter) {
      case 'Kemarin':
        startUtc = todayStartUtc.subtract(const Duration(days: 1));
        endUtc = todayStartUtc;
        break;
      case '7 Hari':
        startUtc = todayStartUtc.subtract(const Duration(days: 6));
        break;
      case 'Hari Ini':
      default:
        startUtc = todayStartUtc;
        break;
    }

    var query = _client
        .from('check_ins')
        .select(
          'id, member_id, method, result, reason, checked_in_at, members(name, code)',
        )
        .gte('checked_in_at', startUtc.toIso8601String());

    if (endUtc != null) {
      query = query.lt('checked_in_at', endUtc.toIso8601String());
    }

    final rows = await query.order('checked_in_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows as List).map((row) {
      final memberMap = row['members'] as Map<String, dynamic>?;
      return CheckInHistoryItem(
        id: row['id'] as String,
        memberId: row['member_id'] as String?,
        memberName: (memberMap?['name'] as String?) ?? 'QR Tidak Dikenal',
        memberCode: (memberMap?['code'] as String?) ?? '-',
        method: (row['method'] as String?) ?? 'qr',
        result: (row['result'] as String?) ?? 'rejected',
        reason: row['reason'] as String?,
        checkedInAt: DateTime.parse(row['checked_in_at'] as String),
      );
    }).toList();
  }
}
