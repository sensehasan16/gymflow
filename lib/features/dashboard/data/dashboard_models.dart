/// Ringkasan pembayaran yang menunggu verifikasi untuk Dashboard & Perlu Tindakan.
class PendingPaymentSummary {
  const PendingPaymentSummary({
    required this.paymentId,
    required this.memberName,
    required this.method,
    required this.amount,
    required this.createdAt,
  });

  final String paymentId;
  final String memberName;
  final String method;
  final int amount;
  final DateTime createdAt;

  String get methodLabel => method == 'midtrans' ? 'Midtrans' : 'Tunai';
}

/// Ringkasan membership yang akan berakhir dalam <= 7 hari.
class ExpiringMembershipSummary {
  const ExpiringMembershipSummary({
    required this.membershipId,
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.planName,
    required this.endDate,
    required this.daysRemaining,
  });

  final String membershipId;
  final String memberId;
  final String memberName;
  final String memberCode;
  final String planName;
  final DateTime endDate;
  final int daysRemaining;
}

/// Ringkasan check-in terbaru untuk Dashboard.
class RecentCheckInSummary {
  const RecentCheckInSummary({
    required this.id,
    required this.memberName,
    required this.result,
    required this.method,
    required this.checkedInAt,
    this.reason,
  });

  final String id;
  final String memberName;
  final String result;
  final String method;
  final DateTime checkedInAt;
  final String? reason;
}

/// Agregasi data Dashboard sesuai PRD 5.2.
class DashboardSummary {
  const DashboardSummary({
    required this.totalMembers,
    required this.activeMembers,
    required this.expiringSoonCount,
    required this.expiredCount,
    required this.monthlyRevenue,
    required this.todayCheckInsCount,
    required this.pendingPayments,
    required this.expiringMemberships,
    required this.recentCheckIns,
  });

  final int totalMembers;
  final int activeMembers;
  final int expiringSoonCount;
  final int expiredCount;
  final int monthlyRevenue;
  final int todayCheckInsCount;
  final List<PendingPaymentSummary> pendingPayments;
  final List<ExpiringMembershipSummary> expiringMemberships;
  final List<RecentCheckInSummary> recentCheckIns;

  int get needsActionCount =>
      pendingPayments.length + expiringMemberships.length;

  factory DashboardSummary.empty() => const DashboardSummary(
        totalMembers: 0,
        activeMembers: 0,
        expiringSoonCount: 0,
        expiredCount: 0,
        monthlyRevenue: 0,
        todayCheckInsCount: 0,
        pendingPayments: [],
        expiringMemberships: [],
        recentCheckIns: [],
      );
}
