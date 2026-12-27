import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/member_models.dart';

/// Kartu Member Digital sesuai PRD 5.8 & desain `detail_member/screen.png`.
/// Ketuk kartu untuk membalik 3D (sumbu Y, 500 ms) antara data member dan QR besar.
/// Fitur simpan & bagikan tetap menangkap sisi depan lengkap (data member + QR).
class MemberDigitalCard extends StatefulWidget {
  const MemberDigitalCard({
    super.key,
    required this.member,
    this.cardKey,
  });

  final MemberListItem member;
  final GlobalKey? cardKey;

  @override
  State<MemberDigitalCard> createState() => _MemberDigitalCardState();
}

class _MemberDigitalCardState extends State<MemberDigitalCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _flipController.stop();
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isShowingBack =
        _flipController.status == AnimationStatus.completed ||
        _flipController.status == AnimationStatus.forward ||
        _flipController.value >= 0.5;

    if (reduceMotion) {
      _flipController.value = isShowingBack ? 0.0 : 1.0;
      return;
    }

    if (isShowingBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
  }

  Widget _buildFrontCard() {
    final member = widget.member;
    return Container(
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
  }

  Widget _buildBackCard() {
    final member = widget.member;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.accentCyan),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 170,
            height: 170,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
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
          const SizedBox(height: 12),
          Text(
            member.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            member.qrActive
                ? 'ID Member: ${member.code}'
                : 'QR Nonaktif · ${member.code}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: member.qrActive ? AppColors.accentCyan : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }

  /// Layout khusus untuk ekspor gambar (Simpan / Bagikan Kartu):
  /// Selalu menggunakan ukuran kartu mobile (lebar tetap 360) dengan QR besar
  /// agar mudah dipindai dan tidak melebar saat diekspor dari layar lebar.
  Widget _buildExportCard() {
    final member = widget.member;
    return Container(
      width: 360,
      padding: const EdgeInsets.all(16),
      color: AppColors.background,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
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
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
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
            Text(
              member.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ID Member: ${member.code}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.accentCyan,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 220,
              height: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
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
              const SizedBox(height: 6),
              const Text(
                'QR Nonaktif',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.danger,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              member.latestPlanName ?? 'Belum Ada Paket',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.accentWarm,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              member.latestEndDate != null
                  ? 'Berlaku sampai ${DateFormatter.fullDate(member.latestEndDate!)}'
                  : 'Belum ada masa berlaku aktif',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Tunjukkan QR Code ini saat check-in di resepsionis',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final interactiveCard = GestureDetector(
      onTap: _toggleFlip,
      child: Animate(
        controller: _flipController,
        autoPlay: false,
      ).custom(
        duration: 500.ms,
        curve: Curves.easeInOut,
        builder: (context, value, _) {
          final angle = value * math.pi;
          final showBack = angle > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: _buildBackCard(),
                  )
                : _buildFrontCard(),
          );
        },
      ),
    );

    if (widget.cardKey == null) return interactiveCard;

    // Boundary ekspor selalu merender kartu potret ukuran HP (360px) dengan QR besar
    // agar hasil Simpan & Bagikan rapi baik dari HP maupun layar lebar.
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.005,
              child: RepaintBoundary(
                key: widget.cardKey,
                child: _buildExportCard(),
              ),
            ),
          ),
        ),
        interactiveCard,
      ],
    );
  }
}
