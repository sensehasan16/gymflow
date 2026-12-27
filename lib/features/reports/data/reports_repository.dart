import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'report_models.dart';

/// Repository agregasi data laporan operasional dan pendapatan dari Supabase (PRD 5.12).
class ReportsRepository {
  ReportsRepository(this._client);

  final SupabaseClient _client;

  Future<ReportSummary> fetchReport(ReportPeriod period) async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final todayWib = DateTime(nowWib.year, nowWib.month, nowWib.day);

    final DateTime startWib;
    switch (period) {
      case ReportPeriod.thisMonth:
        startWib = DateTime(nowWib.year, nowWib.month, 1);
        break;
      case ReportPeriod.threeMonths:
        startWib = DateTime(nowWib.year, nowWib.month - 2, 1);
        break;
      case ReportPeriod.thisYear:
        startWib = DateTime(nowWib.year, 1, 1);
        break;
    }

    final startUtc = DateTime.utc(
      startWib.year,
      startWib.month,
      startWib.day,
    ).subtract(const Duration(hours: 7));

    final results = await Future.wait([
      _client
          .from('payments')
          .select('amount, status, verified_at, created_at')
          .gte('created_at', startUtc.toIso8601String()),
      _client
          .from('check_ins')
          .select('result, checked_in_at')
          .gte('checked_in_at', startUtc.toIso8601String()),
      _client
          .from('members')
          .select('id, created_at')
          .gte('created_at', startUtc.toIso8601String()),
      _client
          .from('memberships')
          .select('member_id, status, end_date, membership_plans(name)'),
      _client
          .from('trainer_bookings')
          .select('total_amount, paid_at')
          .eq('payment_status', 'paid')
          .gte('paid_at', startUtc.toIso8601String()),
    ]);

    final paymentRows = List<Map<String, dynamic>>.from(results[0] as List);
    final checkInRows = List<Map<String, dynamic>>.from(results[1] as List);
    final newMemberRows = List<Map<String, dynamic>>.from(results[2] as List);
    final membershipRows = List<Map<String, dynamic>>.from(results[3] as List);
    final trainerPaidRows = List<Map<String, dynamic>>.from(results[4] as List);

    var totalRevenue = 0;
    var paidCount = 0;
    var pendingCount = 0;
    var rejectedCount = 0;
    var cancelledCount = 0;

    final bucketTotals = <String, int>{};
    final bucketOrder = <String>[];

    if (period == ReportPeriod.thisMonth) {
      for (final label in ['M1', 'M2', 'M3', 'M4']) {
        bucketTotals[label] = 0;
        bucketOrder.add(label);
      }
    } else if (period == ReportPeriod.threeMonths) {
      for (var i = 0; i < 3; i++) {
        final d = DateTime(startWib.year, startWib.month + i, 1);
        final label = DateFormat('MMM', 'id_ID').format(d);
        bucketTotals[label] = 0;
        bucketOrder.add(label);
      }
    } else {
      for (var m = 1; m <= nowWib.month; m++) {
        final d = DateTime(nowWib.year, m, 1);
        final label = DateFormat('MMM', 'id_ID').format(d);
        bucketTotals[label] = 0;
        bucketOrder.add(label);
      }
    }

    for (final p in paymentRows) {
      final status = p['status'] as String?;
      final amount = (p['amount'] as num?)?.toInt() ?? 0;

      switch (status) {
        case 'paid':
          paidCount++;
          totalRevenue += amount;
          final refStr =
              (p['verified_at'] as String?) ?? (p['created_at'] as String);
          final refWib = DateTime.parse(refStr).toUtc().add(
            const Duration(hours: 7),
          );
          final label = period == ReportPeriod.thisMonth
              ? _weekLabel(refWib.day)
              : DateFormat('MMM', 'id_ID').format(refWib);
          if (bucketTotals.containsKey(label)) {
            bucketTotals[label] = (bucketTotals[label] ?? 0) + amount;
          }
          break;
        case 'pending':
          pendingCount++;
          break;
        case 'rejected':
          rejectedCount++;
          break;
        case 'cancelled':
          cancelledCount++;
          break;
      }
    }

    final totalCheckIns = checkInRows
        .where((c) => c['result'] == 'success')
        .length;
    final totalDays = todayWib.difference(startWib).inDays + 1;
    final avgCheckIns = totalDays > 0 ? totalCheckIns / totalDays : 0.0;

    final activeMemberIds = <String>{};
    final expiredMemberIds = <String>{};
    final activePlanCounts = <String, int>{};

    for (final m in membershipRows) {
      final status = m['status'] as String?;
      final memberId = m['member_id'] as String;
      final endDateStr = m['end_date'] as String?;
      final endDate = endDateStr != null ? DateTime.tryParse(endDateStr) : null;

      if (status == 'active' && endDate != null) {
        final endOnly = DateTime(endDate.year, endDate.month, endDate.day);
        if (!endOnly.isBefore(todayWib)) {
          activeMemberIds.add(memberId);
          final planMap = m['membership_plans'] as Map<String, dynamic>?;
          final planName = (planMap?['name'] as String?) ?? 'Lainnya';
          activePlanCounts[planName] = (activePlanCounts[planName] ?? 0) + 1;
        } else {
          expiredMemberIds.add(memberId);
        }
      } else if (status == 'expired') {
        expiredMemberIds.add(memberId);
      }
    }
    expiredMemberIds.removeAll(activeMemberIds);

    final totalActivePlans = activePlanCounts.values.fold<int>(
      0,
      (sum, v) => sum + v,
    );
    final distribution = activePlanCounts.entries.map((e) {
      final pct = totalActivePlans > 0
          ? (e.value / totalActivePlans) * 100
          : 0.0;
      return PlanDistributionItem(
        planName: e.key,
        count: e.value,
        percentage: pct,
      );
    }).toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final buckets = bucketOrder
        .map((k) => RevenueBucket(label: k, amount: bucketTotals[k] ?? 0))
        .toList();

    var trainerRevenue = 0;
    var trainerPaidCount = 0;
    for (final tb in trainerPaidRows) {
      final paidAtStr = tb['paid_at'] as String?;
      final amount = (tb['total_amount'] as num?)?.toInt() ?? 0;
      if (paidAtStr == null || amount <= 0) continue;

      final paidWib = DateTime.parse(paidAtStr).toUtc().add(
        const Duration(hours: 7),
      );
      final paidDateWib = DateTime(paidWib.year, paidWib.month, paidWib.day);
      if (!paidDateWib.isBefore(startWib)) {
        trainerRevenue += amount;
        trainerPaidCount++;
      }
    }

    return ReportSummary(
      periodLabel: period.label,
      totalRevenue: totalRevenue,
      trainerRevenue: trainerRevenue,
      trainerPaidCount: trainerPaidCount,
      totalCheckIns: totalCheckIns,
      avgCheckInsPerDay: avgCheckIns,
      newMembersCount: newMemberRows.length,
      activeMembersCount: activeMemberIds.length,
      expiredMembersCount: expiredMemberIds.length,
      paidCount: paidCount,
      pendingCount: pendingCount,
      rejectedCount: rejectedCount,
      cancelledCount: cancelledCount,
      revenueBuckets: buckets,
      planDistribution: distribution,
    );
  }

  String _weekLabel(int day) {
    if (day <= 7) return 'M1';
    if (day <= 14) return 'M2';
    if (day <= 21) return 'M3';
    return 'M4';
  }
}
