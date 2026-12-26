import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/whatsapp_helper.dart';
import 'member_models.dart';

/// Repository CRUD data member dan riwayat terkait di Supabase.
class MembersRepository {
  MembersRepository(this._client);

  final SupabaseClient _client;

  Future<List<MemberListItem>> fetchMembers() async {
    final rows = await _client
        .from('members')
        .select(
          'id, code, name, whatsapp, gender, address, qr_token, qr_active, is_active, created_at, '
          'memberships(id, start_date, end_date, status, created_at, membership_plans(name, duration_days))',
        )
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows as List)
        .map(_mapMemberListItem)
        .toList();
  }

  Future<MemberDetail> fetchMemberDetail(String memberId) async {
    final memberRow = await _client
        .from('members')
        .select(
          'id, code, name, whatsapp, gender, address, qr_token, qr_active, is_active, created_at, '
          'memberships(id, start_date, end_date, status, created_at, membership_plans(name, duration_days), payments(id, amount, method, status, created_at))',
        )
        .eq('id', memberId)
        .single();

    final checkInRows = await _client
        .from('check_ins')
        .select('id, method, result, reason, checked_in_at')
        .eq('member_id', memberId)
        .order('checked_in_at', ascending: false)
        .limit(20);

    final memberItem = _mapMemberListItem(memberRow);
    final rawMemberships = List<Map<String, dynamic>>.from(
      (memberRow['memberships'] as List?) ?? const [],
    )..sort((a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String));

    final memberships = <MemberMembershipHistory>[];
    final payments = <MemberPaymentHistory>[];

    for (final m in rawMemberships) {
      final planMap = m['membership_plans'] as Map<String, dynamic>?;
      memberships.add(
        MemberMembershipHistory(
          id: m['id'] as String,
          planName: (planMap?['name'] as String?) ?? '-',
          startDate: m['start_date'] != null
              ? DateTime.tryParse(m['start_date'] as String)
              : null,
          endDate: m['end_date'] != null
              ? DateTime.tryParse(m['end_date'] as String)
              : null,
          status: (m['status'] as String?) ?? 'pending_payment',
          createdAt: DateTime.parse(m['created_at'] as String),
        ),
      );

      final rawPayments = List<Map<String, dynamic>>.from(
        (m['payments'] as List?) ?? const [],
      );
      for (final p in rawPayments) {
        payments.add(
          MemberPaymentHistory(
            id: p['id'] as String,
            amount: (p['amount'] as num?)?.toInt() ?? 0,
            method: (p['method'] as String?) ?? 'cash',
            status: (p['status'] as String?) ?? 'pending',
            createdAt: DateTime.parse(p['created_at'] as String),
          ),
        );
      }
    }

    payments.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final checkIns = List<Map<String, dynamic>>.from(checkInRows as List)
        .map(
          (c) => MemberCheckInHistory(
            id: c['id'] as String,
            method: (c['method'] as String?) ?? 'qr',
            result: (c['result'] as String?) ?? 'rejected',
            reason: c['reason'] as String?,
            checkedInAt: DateTime.parse(c['checked_in_at'] as String),
          ),
        )
        .toList();

    return MemberDetail(
      member: memberItem,
      memberships: memberships,
      payments: payments,
      checkIns: checkIns,
    );
  }

  Future<MemberListItem> createMember({
    required String name,
    required String whatsapp,
    required String gender,
    String? address,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp tidak valid.');
    }

    final inserted = await _client
        .from('members')
        .insert({
          'code': '',
          'name': name.trim(),
          'whatsapp': normalizedPhone,
          'gender': gender,
          'address': (address ?? '').trim().isEmpty ? null : address!.trim(),
        })
        .select(
          'id, code, name, whatsapp, gender, address, qr_token, qr_active, is_active, created_at',
        )
        .single();

    return _mapMemberListItem(inserted);
  }

  Future<void> updateMember({
    required String id,
    required String name,
    required String whatsapp,
    required String gender,
    String? address,
  }) async {
    final normalizedPhone = WhatsAppHelper.normalizePhone(whatsapp);
    if (normalizedPhone == null) {
      throw const FormatException('Nomor WhatsApp tidak valid.');
    }

    await _client
        .from('members')
        .update({
          'name': name.trim(),
          'whatsapp': normalizedPhone,
          'gender': gender,
          'address': (address ?? '').trim().isEmpty ? null : address!.trim(),
        })
        .eq('id', id);
  }

  Future<void> setMemberActive(String id, bool isActive) async {
    await _client
        .from('members')
        .update({'is_active': isActive})
        .eq('id', id);
  }

  /// Membuat ulang token QR acak melalui RPC `regenerate_member_qr`.
  Future<String> regenerateQr(String memberId) async {
    final result = await _client.rpc(
      'regenerate_member_qr',
      params: {'p_member_id': memberId},
    );
    return result as String;
  }

  /// Mengaktifkan atau menonaktifkan QR Code member.
  Future<void> setQrActive(String memberId, bool qrActive) async {
    await _client
        .from('members')
        .update({'qr_active': qrActive})
        .eq('id', memberId);
  }

  MemberListItem _mapMemberListItem(Map<String, dynamic> row) {
    final isActive = (row['is_active'] as bool?) ?? true;
    final rawMemberships = List<Map<String, dynamic>>.from(
      (row['memberships'] as List?) ?? const [],
    );

    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayWib = DateTime(nowWib.year, nowWib.month, nowWib.day);

    Map<String, dynamic>? activeMembership;
    Map<String, dynamic>? latestMembership;

    rawMemberships.sort(
      (a, b) => (b['created_at'] as String).compareTo(a['created_at'] as String),
    );
    if (rawMemberships.isNotEmpty) {
      latestMembership = rawMemberships.first;
    }

    for (final m in rawMemberships) {
      if (m['status'] == 'active' && m['end_date'] != null) {
        final end = DateTime.tryParse(m['end_date'] as String);
        if (end != null) {
          final endOnly = DateTime(end.year, end.month, end.day);
          if (!endOnly.isBefore(todayWib)) {
            activeMembership = m;
            break;
          }
        }
      }
    }

    final displayMembership = activeMembership ?? latestMembership;
    final planMap =
        displayMembership?['membership_plans'] as Map<String, dynamic>?;
    final latestPlanName = planMap?['name'] as String?;
    final latestPlanDurationDays =
        (planMap?['duration_days'] as num?)?.toInt();
    final latestEndDate = displayMembership?['end_date'] != null
        ? DateTime.tryParse(displayMembership!['end_date'] as String)
        : null;

    MemberStatusCategory category;
    if (!isActive) {
      category = MemberStatusCategory.inactive;
    } else if (activeMembership != null && latestEndDate != null) {
      final endOnly = DateTime(
        latestEndDate.year,
        latestEndDate.month,
        latestEndDate.day,
      );
      final remaining = endOnly.difference(todayWib).inDays;
      category = remaining <= 7
          ? MemberStatusCategory.expiringSoon
          : MemberStatusCategory.active;
    } else if (rawMemberships.any(
      (m) => m['status'] == 'expired' || m['status'] == 'active',
    )) {
      category = MemberStatusCategory.expired;
    } else {
      category = MemberStatusCategory.noMembership;
    }

    return MemberListItem(
      id: row['id'] as String,
      code: row['code'] as String,
      name: row['name'] as String,
      whatsapp: row['whatsapp'] as String,
      gender: row['gender'] as String,
      address: row['address'] as String?,
      qrToken: row['qr_token'] as String,
      qrActive: (row['qr_active'] as bool?) ?? true,
      isActive: isActive,
      createdAt: DateTime.parse(row['created_at'] as String),
      latestPlanName: latestPlanName,
      latestPlanDurationDays: latestPlanDurationDays,
      latestEndDate: latestEndDate,
      statusCategory: category,
    );
  }
}
