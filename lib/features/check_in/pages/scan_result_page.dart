import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/check_in_models.dart';

/// Halaman Hasil Scan Check-in sesuai `scan_berhasil/screen.png` & `scan_ditolak/screen.png`.
class ScanResultPage extends StatelessWidget {
  const ScanResultPage({
    super.key,
    required this.isSuccess,
    this.result,
  });

  final bool isSuccess;
  final CheckInResult? result;

  @override
  Widget build(BuildContext context) {
    final ok = result?.success ?? isSuccess;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final checkedTime = result?.checkedInAt ?? DateTime.now();
    final methodLabel =
        (result?.method == 'manual') ? 'Input Manual' : 'QR Scan';

    final statusIconBadge = Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ok ? AppColors.success : AppColors.danger,
      ),
      child: Icon(
        ok ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
        color: ok ? AppColors.textOnPrimary : AppColors.textPrimary,
        size: 38,
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                    tooltip: 'Kembali',
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Hasil Scan',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Kartu Status Hasil
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                    color: ok ? AppColors.border : AppColors.danger,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  child: Column(
                    children: [
                      if (reduceMotion)
                        statusIconBadge
                      else if (ok)
                        statusIconBadge
                            .animate()
                            .fadeIn(duration: 250.ms)
                            .scale(
                              begin: const Offset(0.5, 0.5),
                              end: const Offset(1, 1),
                              duration: 350.ms,
                              curve: Curves.easeOutBack,
                            )
                      else
                        statusIconBadge
                            .animate()
                            .fadeIn(duration: 250.ms)
                            .scale(
                              begin: const Offset(0.6, 0.6),
                              end: const Offset(1, 1),
                              duration: 250.ms,
                              curve: Curves.easeOut,
                            )
                            .shakeX(hz: 3, amount: 6, duration: 350.ms),
                      const SizedBox(height: 14),
                      Text(
                        ok ? 'Check-in Berhasil!' : 'Check-in Ditolak',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ok
                            ? '${DateFormatter.timeWib(checkedTime)} · $methodLabel'
                            : (result?.reason ?? 'Check-in tidak dapat diproses'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: ok ? FontWeight.w500 : FontWeight.w600,
                          color: ok
                              ? AppColors.textSecondary
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Kartu Info Member (jika member ditemukan)
              if (result?.memberName != null)
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            InitialAvatar(
                              name: result!.memberName!,
                              radius: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    result!.memberName!,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    result!.memberCode ?? '-',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accentCyan,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: ok ? 'Aktif' : 'Ditolak',
                              color: ok ? AppColors.success : AppColors.danger,
                              foregroundColor: ok
                                  ? AppColors.textOnPrimary
                                  : AppColors.textPrimary,
                            ),
                          ],
                        ),
                        if (ok && result?.planName != null) ...[
                          const Divider(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Paket',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    result!.planName!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Sisa Masa Aktif',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${result!.remainingDays ?? 0} Hari',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.accentCyan,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

              const Spacer(),

              if (ok) ...[
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan Member Berikutnya'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => context.go('/'),
                  child: const Text('Kembali ke Dashboard'),
                ),
              ] else ...[
                if (result?.memberId != null) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () {
                      final memberId = result!.memberId!;
                      context.pop();
                      context.push('/member/$memberId');
                    },
                    icon: const Icon(Icons.person_outline_rounded),
                    label: const Text('Lihat Detail Member'),
                  ),
                  const SizedBox(height: 10),
                ],
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => context.pop(),
                  child: const Text('Scan Ulang'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
