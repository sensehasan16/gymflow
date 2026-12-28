import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/scale_tap.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../memberships/widgets/create_membership_sheet.dart';
import '../data/payment_models.dart';
import '../providers/payments_provider.dart';

/// Tampilan tab Transaksi sesuai desain `transaksi/screen.png` & PRD 5.6.
class PaymentsTabView extends ConsumerWidget {
  const PaymentsTabView({super.key});

  static const _filters = [
    'Semua',
    'Menunggu',
    'Lunas',
    'Ditolak',
    'Dibatalkan',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(paymentsListProvider);
    final selectedFilter = ref.watch(paymentStatusFilterProvider);

    return paymentsAsync.when(
      loading: () => const ListCardShimmer(itemCount: 4, itemHeight: 96),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat daftar transaksi.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(paymentsListProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (payments) {
        final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
        final todayStartUtc = DateTime.utc(
          nowWib.year,
          nowWib.month,
          nowWib.day,
        ).subtract(const Duration(hours: 7));

        var todayRevenue = 0;
        var pendingCount = 0;

        for (final p in payments) {
          if (p.status == 'pending') pendingCount++;
          if (p.status == 'paid') {
            final refTime = (p.verifiedAt ?? p.createdAt).toUtc();
            if (!refTime.isBefore(todayStartUtc)) {
              todayRevenue += p.amount;
            }
          }
        }

        final filtered = payments.where((p) {
          return switch (selectedFilter) {
            'Menunggu' => p.status == 'pending',
            'Lunas' => p.status == 'paid',
            'Ditolak' => p.status == 'rejected',
            'Dibatalkan' => p.status == 'cancelled',
            _ => true,
          };
        }).toList();

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(paymentsListProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Verifikasi & riwayat pembayaran',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => showCreateMembershipSheet(
                      context,
                      ref,
                      title: 'Catat Pembayaran Membership',
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Catat'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _SummaryBox(
                      label: 'Masuk Hari Ini',
                      value: CurrencyFormatter.format(todayRevenue),
                      valueColor: AppColors.accentCyan,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SummaryBox(
                      label: 'Menunggu Verifikasi',
                      value: '$pendingCount Transaksi',
                      valueColor: AppColors.accentWarm,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final isSelected = selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => ref
                            .read(paymentStatusFilterProvider.notifier)
                            .setFilter(filter),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primaryButton
                                : AppColors.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primaryButton
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? AppColors.textOnPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada transaksi untuk filter ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PaymentCard(payment: item),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryBox extends StatelessWidget {
  const _SummaryBox({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.payment});

  final PaymentRecord payment;

  @override
  Widget build(BuildContext context) {
    return ScaleTap(
      onTap: () => context.push('/transaksi/detail/${payment.id}'),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () => context.push('/transaksi/detail/${payment.id}'),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              payment.memberName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: payment.statusLabel,
                            color: payment.statusColor,
                            foregroundColor: payment.statusForegroundColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${payment.methodLabel} · ${DateFormatter.shortDate(payment.createdAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.format(payment.amount),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: payment.status == 'pending'
                              ? AppColors.accentCyan
                              : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (payment.status == 'pending' && payment.method == 'cash')
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () =>
                        context.push('/transaksi/detail/${payment.id}'),
                    child: const Text('Verifikasi'),
                  )
                else
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
