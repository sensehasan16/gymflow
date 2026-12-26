import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/status_badge.dart';
import '../data/membership_plan_model.dart';
import '../providers/membership_plans_provider.dart';
import 'plan_form_sheet.dart';

/// Tampilan tab Paket Membership sesuai desain `paket_membership/screen.png`.
class PlansTabView extends ConsumerWidget {
  const PlansTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(membershipPlansProvider);

    return plansAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat daftar paket.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(membershipPlansProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (plans) {
        final activeCount = plans.where((p) => p.isActive).length;

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(membershipPlansProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$activeCount paket aktif tersedia',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => showPlanFormSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (plans.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada paket membership.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...plans.map(
                  (plan) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _PlanCard(plan: plan),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.plan});

  final MembershipPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 132,
            width: double.infinity,
            child: Image.asset(
              plan.localImageAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: AppColors.secondarySurface,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        plan.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      label: plan.isActive ? 'Aktif' : 'Nonaktif',
                      color: plan.isActive
                          ? AppColors.success
                          : AppColors.secondarySurface,
                      foregroundColor: plan.isActive
                          ? AppColors.textOnPrimary
                          : AppColors.textPrimary,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${plan.description ?? 'Akses fasilitas gym'} · ${plan.durationDays} Hari',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        CurrencyFormatter.format(plan.price),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accentCyan,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final nextActive = !plan.isActive;
                        final ok = await showConfirmDialog(
                          context,
                          title: nextActive
                              ? 'Aktifkan Paket'
                              : 'Nonaktifkan Paket',
                          message: nextActive
                              ? 'Paket ${plan.name} akan tersedia kembali untuk dipilih.'
                              : 'Paket ${plan.name} tidak dihapus permanen agar riwayat transaksi tetap konsisten.',
                          confirmLabel:
                              nextActive ? 'Aktifkan' : 'Nonaktifkan',
                          isDanger: !nextActive,
                        );
                        if (!ok) return;
                        final repo = ref.read(membershipPlansRepositoryProvider);
                        if (repo == null) return;
                        await repo.setPlanActive(plan.id, nextActive);
                        ref.invalidate(membershipPlansProvider);
                        ref.invalidate(activeMembershipPlansProvider);
                      },
                      child: Text(
                        plan.isActive ? 'Nonaktifkan' : 'Aktifkan',
                        style: TextStyle(
                          fontSize: 12,
                          color: plan.isActive
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.secondarySurface,
                        foregroundColor: AppColors.textPrimary,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () =>
                          showPlanFormSheet(context, ref, plan: plan),
                      child: const Text('Edit Paket'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
