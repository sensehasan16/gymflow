import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../data/membership_models.dart';
import '../providers/memberships_provider.dart';
import 'create_membership_sheet.dart';

/// Tampilan tab Membership sesuai desain `membership/screen.png`.
class MembershipsTabView extends ConsumerWidget {
  const MembershipsTabView({super.key});

  static const _filters = ['Perlu Tindakan', 'Semua Aktif', 'Semua'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membershipsAsync = ref.watch(membershipsListProvider);
    final selectedFilter = ref.watch(membershipFilterProvider);

    return membershipsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat data membership.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(membershipsListProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (items) {
        final activeItems = items.where((m) => m.isCurrentlyActive).toList();
        final expiringItems = items.where((m) => m.isExpiringSoon).toList();
        final expiredItems = items.where((m) => m.isExpiredState).toList();

        final filtered = switch (selectedFilter) {
          'Perlu Tindakan' => items
              .where((m) => m.isExpiringSoon || m.isExpiredState)
              .toList(),
          'Semua Aktif' => activeItems,
          _ => items,
        };

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(membershipsListProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Pantau masa aktif & perpanjangan member',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => ref
                        .read(transactionsTabIndexProvider.notifier)
                        .setIndex(2),
                    child: const Text('Lihat Paket'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MiniStatBox(
                      label: 'Aktif',
                      value: '${activeItems.length}',
                      color: AppColors.accentCyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStatBox(
                      label: 'Segera Habis',
                      value: '${expiringItems.length}',
                      color: AppColors.accentWarm,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStatBox(
                      label: 'Kedaluwarsa',
                      value: '${expiredItems.length}',
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((f) {
                    final isSelected = selectedFilter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => ref
                            .read(membershipFilterProvider.notifier)
                            .setFilter(f),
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
                            f,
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
                      'Tidak ada data membership untuk filter ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (m) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _MembershipCard(record: m),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  const _MiniStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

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
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MembershipCard extends ConsumerWidget {
  const _MembershipCard({required this.record});

  final MembershipRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsRenew = record.isExpiringSoon || record.isExpiredState;
    String subtitle;
    Color subtitleColor = AppColors.textSecondary;

    if (record.status == 'pending_payment') {
      subtitle = '${record.planName} · Menunggu pembayaran';
      subtitleColor = AppColors.accentWarm;
    } else if (record.status == 'cancelled') {
      subtitle = '${record.planName} · Dibatalkan';
      subtitleColor = AppColors.danger;
    } else if (record.isExpiredState && record.endDate != null) {
      subtitle =
          'Kedaluwarsa · ${DateFormatter.shortDate(record.endDate!)}';
      subtitleColor = AppColors.danger;
    } else if (record.isExpiringSoon && record.endDate != null) {
      final rem = record.daysRemaining ?? 0;
      subtitle =
          'Habis dalam $rem hari · ${DateFormatter.shortDate(record.endDate!)}';
    } else if (record.endDate != null) {
      subtitle = 'Aktif s/d ${DateFormatter.shortDate(record.endDate!)}';
    } else {
      subtitle = record.planName;
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            InitialAvatar(name: record.memberName, radius: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.memberName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: subtitleColor),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (needsRenew)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: const StadiumBorder(),
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => showCreateMembershipSheet(
                  context,
                  ref,
                  preselectedMemberId: record.memberId,
                  title: 'Perpanjang Membership',
                ),
                child: const Text('Perpanjang'),
              )
            else if (record.isCurrentlyActive)
              const StatusBadge(
                label: 'Aktif',
                color: AppColors.success,
              )
            else
              StatusBadge(
                label: record.status == 'pending_payment'
                    ? 'Menunggu'
                    : 'Batal',
                color: record.status == 'pending_payment'
                    ? AppColors.accentWarm
                    : AppColors.secondarySurface,
                foregroundColor: record.status == 'pending_payment'
                    ? AppColors.textOnPrimary
                    : AppColors.textPrimary,
              ),
          ],
        ),
      ),
    );
  }
}
