/// Model record membership beserta info member dan paket.
class MembershipRecord {
  const MembershipRecord({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.planId,
    required this.planName,
    required this.durationDays,
    required this.planPrice,
    required this.status,
    required this.createdAt,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String memberId;
  final String memberName;
  final String memberCode;
  final String planId;
  final String planName;
  final int durationDays;
  final int planPrice;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status;
  final DateTime createdAt;

  static DateTime get _todayWib {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    return DateTime(nowWib.year, nowWib.month, nowWib.day);
  }

  int? get daysRemaining {
    if (endDate == null) return null;
    final endOnly = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return endOnly.difference(_todayWib).inDays;
  }

  bool get isCurrentlyActive {
    if (status != 'active' || endDate == null) return false;
    final endOnly = DateTime(endDate!.year, endDate!.month, endDate!.day);
    return !endOnly.isBefore(_todayWib);
  }

  bool get isExpiringSoon {
    if (!isCurrentlyActive) return false;
    final rem = daysRemaining ?? 999;
    return rem >= 0 && rem <= 7;
  }

  bool get isExpiredState {
    if (status == 'expired') return true;
    if (status == 'active' && endDate != null) {
      final endOnly = DateTime(endDate!.year, endDate!.month, endDate!.day);
      return endOnly.isBefore(_todayWib);
    }
    return false;
  }
}

class CreateMembershipResult {
  const CreateMembershipResult({
    required this.membershipId,
    required this.paymentId,
    this.midtransWarning,
  });

  final String membershipId;
  final String paymentId;
  final String? midtransWarning;
}
