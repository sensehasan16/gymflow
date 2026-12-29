import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/scale_tap.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../data/trainer_models.dart';
import '../providers/trainers_provider.dart';
import 'trainer_form_sheet.dart';

/// Tampilan tab Data Trainer sesuai desain `data_trainer/screen.png` & PRD 5.10.
class TrainersTabView extends ConsumerWidget {
  const TrainersTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trainersAsync = ref.watch(trainersListProvider);

    return trainersAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat data trainer.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(trainersListProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (trainers) {
        final activeCount = trainers.where((t) => t.isActive).length;

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(trainersListProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$activeCount pelatih aktif bertugas',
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
                    onPressed: () => showTrainerFormSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (trainers.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada data trainer.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...trainers.map(
                  (t) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TrainerCard(trainer: t),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TrainerCard extends ConsumerWidget {
  const _TrainerCard({required this.trainer});

  final TrainerModel trainer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ScaleTap(
      onTap: () => showTrainerFormSheet(context, ref, trainer: trainer),
      child: Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => showTrainerFormSheet(context, ref, trainer: trainer),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  InitialAvatar(name: trainer.name, radius: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                trainer.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (!trainer.isActive) ...[
                              const SizedBox(width: 8),
                              const StatusBadge(
                                label: 'Nonaktif',
                                color: AppColors.danger,
                                foregroundColor: AppColors.textPrimary,
                              ),
                            ],
                          ],
                        ),
                        if (trainer.description != null &&
                            trainer.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            trainer.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          '${CurrencyFormatter.format(trainer.sessionPrice)}/sesi · ${trainer.activeClientCount} Klien Aktif',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentCyan,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () {
                      ref
                          .read(transactionsTabIndexProvider.notifier)
                          .setIndex(3);
                    },
                    child: const Text('Jadwal'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () async {
                      final next = !trainer.isActive;
                      final ok = await showConfirmDialog(
                        context,
                        title: next
                            ? 'Aktifkan Trainer'
                            : 'Nonaktifkan Trainer',
                        message: next
                            ? '${trainer.name} akan diaktifkan kembali.'
                            : '${trainer.name} tidak akan muncul di pilihan booking baru.',
                        confirmLabel: next ? 'Aktifkan' : 'Nonaktifkan',
                        isDanger: !next,
                      );
                      if (!ok) return;
                      final repo = ref.read(trainersRepositoryProvider);
                      if (repo == null) return;
                      await repo.setTrainerActive(trainer.id, next);
                      ref.invalidate(trainersListProvider);
                    },
                    child: Text(
                      trainer.isActive ? 'Nonaktifkan' : 'Aktifkan',
                      style: TextStyle(
                        fontSize: 12,
                        color: trainer.isActive
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        showTrainerFormSheet(context, ref, trainer: trainer),
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.accentCyan,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
