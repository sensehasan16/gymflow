import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../providers/dashboard_provider.dart';

/// Halaman Perlu Tindakan: menampilkan pembayaran pending & membership berakhir <= 7 hari.
class NeedsActionPage extends ConsumerWidget {
  const NeedsActionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perlu Tindakan')),
      body: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accentCyan),
        ),
        error: (_, _) => const Center(
          child: Text('Gagal memuat daftar tindakan.'),
        ),
        data: (summary) {
          if (summary.needsActionCount == 0) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Semua beres! Tidak ada pembayaran tertunda atau membership yang segera habis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Pembayaran Menunggu Verifikasi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (summary.pendingPayments.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Tidak ada pembayaran menunggu.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...summary.pendingPayments.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          p.memberName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${p.methodLabel} · ${CurrencyFormatter.format(p.amount)}',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                        trailing: const StatusBadge(
                          label: 'Menunggu',
                          color: AppColors.accentWarm,
                        ),
                        onTap: () =>
                            context.push('/transaksi/detail/${p.paymentId}'),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              const Text(
                'Membership Berakhir dalam 7 Hari',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (summary.expiringMemberships.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Tidak ada membership yang segera habis.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...summary.expiringMemberships.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          '${m.memberName} (${m.memberCode})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${m.planName} · Berakhir ${DateFormatter.shortDate(m.endDate)}',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                        trailing: StatusBadge(
                          label: m.daysRemaining == 0
                              ? 'Hari Ini'
                              : '${m.daysRemaining} Hari Lagi',
                          color: AppColors.warning,
                        ),
                        onTap: () => context.push('/member/${m.memberId}'),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
