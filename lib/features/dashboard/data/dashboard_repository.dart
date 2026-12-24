import 'package:supabase_flutter/supabase_flutter.dart';

import 'dashboard_models.dart';

/// Repository pengambil ringkasan data Dashboard dari Supabase.
class DashboardRepository {
  DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardSummary> fetchSummary() async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayWib = DateTime(nowWib.year, nowWib.month, nowWib.day);
    final monthStartWib = DateTime.utc(nowWib.year, nowWib.month, 1)
        .subtract(const Duration(hours: 7));
    final todayStartUtc =
        DateTime.utc(nowWib.year, nowWib.month, nowWib.day)
            .subtract(const Duration(hours: 7));

    final results = await Future.wait([
      _client.from('members').select('id'),
      _client
          .from('memberships')
          .select(
            'id, member_id, end_date, status, members(name, code), membership_plans(name)',
          ),
      _client
          .from('payments')
          .select(
            'id, amount, method, status, created_at, verified_at, memberships(members(name))',
          )
          .inFilter('status', ['pending', 'paid'])
          .order('created_at', ascending: false),
      _client
          .from('check_ins')
          .select('id, result, method, reason, checked_in_at, members(name)')
          .order('checked_in_at', ascending: false)
          .limit(20),
    ]);

    final memberRows = List<Map<String, dynamic>>.from(results[0] as List);
    final membershipRows = List<Map<String, dynamic>>.from(results[1] as List);
    final paymentRows = List<Map<String, dynamic>>.from(results[2] as List);
    final checkInRows = List<Map<String, dynamic>>.from(results[3] as List);

    final activeMemberIds = <String>{};
    final expiredMemberIds = <String>{};
    final expiringList = <ExpiringMembershipSummary>[];

    for (final row in membershipRows) {
      final status = row['status'] as String?;
      final memberId = row['member_id'] as String;
      final endDateStr = row['end_date'] as String?;
      final endDate = endDateStr != null ? DateTime.tryParse(endDateStr) : null;

      if (status == 'active' && endDate != null) {
        final endOnly = DateTime(endDate.year, endDate.month, endDate.day);
        if (!endOnly.isBefore(todayWib)) {
          activeMemberIds.add(memberId);
          final daysRemaining = endOnly.difference(todayWib).inDays;
          if (daysRemaining <= 7) {
            final memberMap = row['members'] as Map<String, dynamic>?;
            final planMap = row['membership_plans'] as Map<String, dynamic>?;
            expiringList.add(
              ExpiringMembershipSummary(
                membershipId: row['id'] as String,
                memberId: memberId,
                memberName: (memberMap?['name'] as String?) ?? 'Member',
                memberCode: (memberMap?['code'] as String?) ?? '-',
                planName: (planMap?['name'] as String?) ?? '-',
                endDate: endOnly,
                daysRemaining: daysRemaining,
              ),
            );
          }
        } else {
          expiredMemberIds.add(memberId);
        }
      } else if (status == 'expired') {
        expiredMemberIds.add(memberId);
      }
    }
    expiredMemberIds.removeAll(activeMemberIds);

    expiringList.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));

    var monthlyRevenue = 0;
    final pendingPayments = <PendingPaymentSummary>[];

    for (final row in paymentRows) {
      final status = row['status'] as String?;
      final amount = (row['amount'] as num?)?.toInt() ?? 0;
      if (status == 'paid') {
        final refDateStr =
            (row['verified_at'] as String?) ?? (row['created_at'] as String);
        final refDate = DateTime.tryParse(refDateStr)?.toUtc();
        if (refDate != null && !refDate.isBefore(monthStartWib)) {
          monthlyRevenue += amount;
        }
      } else if (status == 'pending') {
        final membershipMap = row['memberships'] as Map<String, dynamic>?;
        final memberMap = membershipMap?['members'] as Map<String, dynamic>?;
        pendingPayments.add(
          PendingPaymentSummary(
            paymentId: row['id'] as String,
            memberName: (memberMap?['name'] as String?) ?? 'Member',
            method: (row['method'] as String?) ?? 'cash',
            amount: amount,
            createdAt: DateTime.parse(row['created_at'] as String),
          ),
        );
      }
    }

    var todayCheckInsCount = 0;
    final recentCheckIns = <RecentCheckInSummary>[];
    for (final row in checkInRows) {
      final checkedAt = DateTime.parse(row['checked_in_at'] as String).toUtc();
      final result = (row['result'] as String?) ?? 'rejected';
      if (result == 'success' && !checkedAt.isBefore(todayStartUtc)) {
        todayCheckInsCount++;
      }
      if (recentCheckIns.length < 5) {
        final memberMap = row['members'] as Map<String, dynamic>?;
        recentCheckIns.add(
          RecentCheckInSummary(
            id: row['id'] as String,
            memberName: (memberMap?['name'] as String?) ?? 'QR Tidak Dikenal',
            result: result,
            method: (row['method'] as String?) ?? 'qr',
            checkedInAt: checkedAt,
            reason: row['reason'] as String?,
          ),
        );
      }
    }

    return DashboardSummary(
      totalMembers: memberRows.length,
      activeMembers: activeMemberIds.length,
      expiringSoonCount: expiringList.length,
      expiredCount: expiredMemberIds.length,
      monthlyRevenue: monthlyRevenue,
      todayCheckInsCount: todayCheckInsCount,
      pendingPayments: pendingPayments,
      expiringMemberships: expiringList,
      recentCheckIns: recentCheckIns,
    );
  }
}
