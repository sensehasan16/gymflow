import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

/// Model data trainer sesuai tabel `trainers` (tanpa jam shift).
class TrainerModel {
  const TrainerModel({
    required this.id,
    required this.name,
    required this.whatsapp,
    required this.specialization,
    required this.isActive,
    required this.activeClientCount,
    this.description,
  });

  final String id;
  final String name;
  final String whatsapp;
  final String specialization;
  final String? description;
  final bool isActive;
  final int activeClientCount;
}

/// Model jadwal booking trainer sesuai tabel `trainer_bookings`.
class TrainerBookingModel {
  const TrainerBookingModel({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.memberWhatsapp,
    required this.trainerId,
    required this.trainerName,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.notes,
  });

  final String id;
  final String memberId;
  final String memberName;
  final String memberCode;
  final String memberWhatsapp;
  final String trainerId;
  final String trainerName;
  final DateTime bookingDate;
  final String startTime;
  final String endTime;
  final String? notes;
  final String status;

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
