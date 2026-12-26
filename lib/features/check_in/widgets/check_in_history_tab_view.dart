import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../providers/check_in_provider.dart';

/// Tampilan tab Riwayat Check-in sesuai desain `riwayat_check_in/screen.png` & PRD 5.9.
class CheckInHistoryTabView extends ConsumerWidget {
  const CheckInHistoryTabView({super.key});

  static const _filters = ['Hari Ini', 'Kemarin', '7 Hari'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(checkInHistoryFilterProvider);
    final historyAsync = ref.watch(checkInHistoryProvider);

    return historyAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat riwayat check-in.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(checkInHistoryProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (items) {
        final successCount = items.where((i) => i.isSuccess).length;

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(checkInHistoryProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Text(
                '$successCount kunjungan berhasil ($selectedFilter)',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    final isSelected = selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => ref
                            .read(checkInHistoryFilterProvider.notifier)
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
              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada riwayat check-in pada periode ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Column(
                    children: List.generate(items.length, (index) {
                      final item = items[index];
                      return Column(
                        children: [
                          ListTile(
                            leading: InitialAvatar(
                              name: item.memberName,
                              radius: 20,
                            ),
                            title: Text(
                              item.memberName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              item.isSuccess
                                  ? '${item.methodLabel} · Berhasil'
                                  : '${item.methodLabel} · Ditolak (${item.reason ?? '-'})',
                              style: TextStyle(
                                fontSize: 12,
                                color: item.isSuccess
                                    ? AppColors.textSecondary
                                    : AppColors.danger,
                              ),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  DateFormatter.timeWib(item.checkedInAt),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: item.isSuccess
                                        ? AppColors.accentCyan
                                        : AppColors.danger,
                                  ),
                                ),
                                if (selectedFilter == '7 Hari')
                                  Text(
                                    DateFormatter.shortDate(item.checkedInAt),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (index < items.length - 1)
                            const Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                            ),
                        ],
                      );
                    }),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
