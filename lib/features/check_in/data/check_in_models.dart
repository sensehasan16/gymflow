/// Hasil validasi check-in dari RPC `perform_check_in`.
class CheckInResult {
  const CheckInResult({
    required this.success,
    required this.method,
    this.checkInId,
    this.memberId,
    this.memberName,
    this.memberCode,
    this.planName,
    this.endDate,
    this.remainingDays,
    this.checkedInAt,
    this.reason,
  });

  final bool success;
  final String method;
  final String? checkInId;
  final String? memberId;
  final String? memberName;
  final String? memberCode;
  final String? planName;
  final DateTime? endDate;
  final int? remainingDays;
  final DateTime? checkedInAt;
  final String? reason;

  factory CheckInResult.fromRpc(
    Map<String, dynamic> map, {
    required String fallbackMethod,
  }) {
    return CheckInResult(
      success: (map['success'] as bool?) ?? false,
      method: (map['method'] as String?) ?? fallbackMethod,
      checkInId: map['check_in_id'] as String?,
      memberId: map['member_id'] as String?,
      memberName: map['member_name'] as String?,
      memberCode: map['member_code'] as String?,
      planName: map['plan_name'] as String?,
      endDate: map['end_date'] != null
          ? DateTime.tryParse(map['end_date'] as String)
          : null,
      remainingDays: (map['remaining_days'] as num?)?.toInt(),
      checkedInAt: map['checked_in_at'] != null
          ? DateTime.tryParse(map['checked_in_at'] as String)
          : DateTime.now(),
      reason: map['reason'] as String?,
    );
  }
}

/// Data ringkas member untuk konfirmasi check-in manual.
class ManualMemberLookup {
  const ManualMemberLookup({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;
}

/// Item riwayat check-in pada tabel `check_ins`.
class CheckInHistoryItem {
  const CheckInHistoryItem({
    required this.id,
    required this.memberName,
    required this.memberCode,
    required this.method,
    required this.result,
    required this.checkedInAt,
    this.memberId,
    this.reason,
  });

  final String id;
  final String? memberId;
  final String memberName;
  final String memberCode;
  final String method;
  final String result;
  final String? reason;
  final DateTime checkedInAt;

  bool get isSuccess => result == 'success';

  String get methodLabel => method == 'manual' ? 'Input Manual' : 'QR Scan';
}
