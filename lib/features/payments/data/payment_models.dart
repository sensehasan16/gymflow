import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Model transaksi pembayaran sesuai tabel `payments` (Tunai & Midtrans Sandbox).
class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.membershipId,
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.memberWhatsapp,
    required this.planName,
    required this.amount,
    required this.method,
    required this.status,
    required this.createdAt,
    this.reference,
    this.orderId,
    this.paymentUrl,
    this.midtransTransactionId,
    this.paymentType,
    this.rejectReason,
    this.verifiedAt,
    this.verifiedByName,
  });

  final String id;
  final String membershipId;
  final String memberId;
  final String memberName;
  final String memberCode;
  final String memberWhatsapp;
  final String planName;
  final int amount;
  final String method;
  final String status;
  final String? reference;
  final String? orderId;
  final String? paymentUrl;
  final String? midtransTransactionId;
  final String? paymentType;
  final String? rejectReason;
  final DateTime? verifiedAt;
  final String? verifiedByName;
  final DateTime createdAt;

  String get methodLabel =>
      method == 'midtrans' ? 'Midtrans Sandbox' : 'Tunai';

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

  Color get statusColor {
    switch (status) {
      case 'paid':
        return AppColors.success;
      case 'pending':
        return AppColors.accentWarm;
      case 'rejected':
        return AppColors.danger;
      case 'cancelled':
        return AppColors.secondarySurface;
      default:
        return AppColors.secondarySurface;
    }
  }

  Color get statusForegroundColor {
    switch (status) {
      case 'paid':
      case 'pending':
        return AppColors.textOnPrimary;
      default:
        return AppColors.textPrimary;
    }
  }

  String get displayCode =>
      orderId ?? 'TRX-${id.substring(0, 8).toUpperCase()}';
}
