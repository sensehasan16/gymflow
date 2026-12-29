import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Model data trainer sesuai tabel `trainers` (tanpa jam shift).
class TrainerModel {
  const TrainerModel({
    required this.id,
    required this.name,
    required this.whatsapp,
    required this.sessionPrice,
    required this.isActive,
    required this.activeClientCount,
    this.description,
  });

  final String id;
  final String name;
  final String whatsapp;
  final int sessionPrice;
  final String? description;
  final bool isActive;
  final int activeClientCount;
}

/// Model jadwal booking trainer beserta multi-tanggal dan status pembayaran (Tunai & Midtrans).
class TrainerBookingModel {
  const TrainerBookingModel({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.memberWhatsapp,
    required this.trainerId,
    required this.trainerName,
    required this.dates,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod = 'cash',
    this.orderId,
    this.paymentUrl,
    this.midtransTransactionId,
    this.paymentType,
    this.sessionPrice,
    this.totalAmount,
    this.paidAt,
    this.notes,
  });

  final String id;
  final String memberId;
  final String memberName;
  final String memberCode;
  final String memberWhatsapp;
  final String trainerId;
  final String trainerName;
  final List<DateTime> dates;
  final String startTime;
  final String endTime;
  final int? sessionPrice;
  final int? totalAmount;
  final String paymentStatus;
  final String paymentMethod;
  final String? orderId;
  final String? paymentUrl;
  final String? midtransTransactionId;
  final String? paymentType;
  final DateTime? paidAt;
  final String? notes;
  final String status;

  bool get isPaid => paymentStatus == 'paid';

  bool get isMidtrans => paymentMethod == 'midtrans';

  String get paymentMethodLabel => isMidtrans ? 'Midtrans Sandbox' : 'Tunai';

  String get displayOrderCode =>
      orderId ??
      'BKG-${id.length >= 8 ? id.substring(0, 8).toUpperCase() : id.toUpperCase()}';

  bool get hasRecordedPrice => totalAmount != null && totalAmount! > 0;

  /// Tombol Tandai Lunas manual hanya berlaku untuk metode Tunai.
  bool get canMarkPaid =>
      !isMidtrans &&
      !isPaid &&
      hasRecordedPrice &&
      status != 'cancelled' &&
      status != 'rejected';

  /// Tombol Buka Pembayaran Midtrans & Cek Status berlaku untuk metode Midtrans yang belum lunas.
  bool get canPayWithMidtrans =>
      isMidtrans &&
      !isPaid &&
      hasRecordedPrice &&
      status != 'cancelled' &&
      status != 'rejected';

  /// Booking yang sudah Lunas tidak boleh dibatalkan atau ditolak.
  bool get canCancelOrReject => !isPaid;

  String get paymentStatusLabel => isPaid ? 'Lunas' : 'Belum Dibayar';

  Color get paymentStatusColor =>
      isPaid ? AppColors.success : AppColors.accentWarm;

  String get timeRange {
    final start = startTime.length >= 5 ? startTime.substring(0, 5) : startTime;
    final end = endTime.length >= 5 ? endTime.substring(0, 5) : endTime;
    return '$start – $end WIB';
  }

  String get statusLabel {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'approved':
        return 'Terjadwal';
      case 'rejected':
        return 'Ditolak';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  Color get statusColor {
    switch (status) {
      case 'approved':
        return AppColors.success;
      case 'pending':
        return AppColors.accentWarm;
      case 'completed':
        return AppColors.accentCyan;
      case 'rejected':
        return AppColors.danger;
      case 'cancelled':
      default:
        return AppColors.secondarySurface;
    }
  }

  Color get statusForegroundColor {
    switch (status) {
      case 'approved':
      case 'pending':
      case 'completed':
        return AppColors.textOnPrimary;
      default:
        return AppColors.textPrimary;
    }
  }
}
