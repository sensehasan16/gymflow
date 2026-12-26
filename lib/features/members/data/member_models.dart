import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

enum MemberStatusCategory {
  active,
  expiringSoon,
  expired,
  inactive,
  noMembership,
}

/// Model ringkas member untuk daftar dan detail.
class MemberListItem {
  const MemberListItem({
    required this.id,
    required this.code,
    required this.name,
    required this.whatsapp,
    required this.gender,
    required this.qrToken,
    required this.qrActive,
    required this.isActive,
    required this.createdAt,
    required this.statusCategory,
    this.address,
    this.latestPlanName,
    this.latestPlanDurationDays,
    this.latestEndDate,
  });

  final String id;
  final String code;
  final String name;
  final String whatsapp;
  final String gender;
  final String? address;
  final String qrToken;
  final bool qrActive;
  final bool isActive;
  final DateTime createdAt;
  final String? latestPlanName;
  final int? latestPlanDurationDays;
  final DateTime? latestEndDate;
  final MemberStatusCategory statusCategory;

  /// Paket harian (durasi <= 1 hari) tidak memerlukan kartu member digital.
  bool get isDailyPlanOnly =>
      latestPlanDurationDays != null && latestPlanDurationDays! <= 1;

  String get statusLabel {
    switch (statusCategory) {
      case MemberStatusCategory.active:
        return 'Aktif';
      case MemberStatusCategory.expiringSoon:
        return 'Segera Habis';
      case MemberStatusCategory.expired:
        return 'Kedaluwarsa';
      case MemberStatusCategory.inactive:
        return 'Nonaktif';
      case MemberStatusCategory.noMembership:
        return 'Belum Ada Paket';
    }
  }

  Color get statusColor {
    switch (statusCategory) {
      case MemberStatusCategory.active:
        return AppColors.success;
      case MemberStatusCategory.expiringSoon:
        return AppColors.accentWarm;
      case MemberStatusCategory.expired:
      case MemberStatusCategory.inactive:
        return AppColors.danger;
      case MemberStatusCategory.noMembership:
        return AppColors.secondarySurface;
    }
  }

  Color get statusForegroundColor {
    switch (statusCategory) {
      case MemberStatusCategory.inactive:
      case MemberStatusCategory.expired:
      case MemberStatusCategory.noMembership:
        return AppColors.textPrimary;
      case MemberStatusCategory.active:
      case MemberStatusCategory.expiringSoon:
        return AppColors.textOnPrimary;
    }
  }
}

class MemberMembershipHistory {
  const MemberMembershipHistory({
    required this.id,
    required this.planName,
    required this.status,
    required this.createdAt,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String planName;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status;
  final DateTime createdAt;

  String get statusLabel {
    switch (status) {
      case 'active':
        return 'Aktif';
      case 'pending_payment':
        return 'Menunggu Bayar';
      case 'expired':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }
}

class MemberPaymentHistory {
  const MemberPaymentHistory({
    required this.id,
    required this.amount,
    required this.method,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final int amount;
  final String method;
  final String status;
  final DateTime createdAt;

  String get methodLabel => method == 'midtrans' ? 'Midtrans' : 'Tunai';

  String get statusLabel {
    switch (status) {
      case 'paid':
        return 'Lunas';
      case 'pending':
        return 'Menunggu';
      case 'rejected':
        return 'Ditolak';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }
}

class MemberCheckInHistory {
  const MemberCheckInHistory({
    required this.id,
    required this.method,
    required this.result,
    required this.checkedInAt,
    this.reason,
  });

  final String id;
  final String method;
  final String result;
  final String? reason;
  final DateTime checkedInAt;
}

class MemberDetail {
  const MemberDetail({
    required this.member,
    required this.memberships,
    required this.payments,
    required this.checkIns,
  });

  final MemberListItem member;
  final List<MemberMembershipHistory> memberships;
  final List<MemberPaymentHistory> payments;
  final List<MemberCheckInHistory> checkIns;
}
