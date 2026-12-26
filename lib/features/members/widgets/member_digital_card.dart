import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/member_models.dart';

/// Kartu Member Digital sesuai PRD 5.8 & desain `detail_member/screen.png`.
/// Memuat nama gym, nama member, kode member, paket, tanggal berlaku, status, dan QR Code.
class MemberDigitalCard extends StatelessWidget {
  const MemberDigitalCard({
    super.key,
    required this.member,
    this.cardKey,
  });

  final MemberListItem member;
  final GlobalKey? cardKey;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GYMFLOW',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      GymConfig.gymName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: member.statusLabel,
                color: member.statusColor,
                foregroundColor: member.statusForegroundColor,
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID Member: ${member.code}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentCyan,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      member.latestPlanName ?? 'Belum Ada Paket',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentWarm,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      member.latestEndDate != null
                          ? 'Berlaku sampai ${DateFormatter.fullDate(member.latestEndDate!)}'
                          : 'Belum ada masa berlaku aktif',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Opacity(
                      opacity: member.qrActive ? 1.0 : 0.28,
                      child: QrImageView(
                        data: member.qrToken,
                        version: QrVersions.auto,
                        padding: EdgeInsets.zero,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: AppColors.background,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: AppColors.background,
                        ),
                      ),
                    ),
                  ),
                  if (!member.qrActive) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'QR Nonaktif',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );

    if (cardKey == null) return card;
    return RepaintBoundary(key: cardKey, child: card);
  }
}
