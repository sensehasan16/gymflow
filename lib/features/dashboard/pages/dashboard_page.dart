import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/dashboard_models.dart';
import '../providers/dashboard_provider.dart';

/// Halaman Dashboard admin (PRD 5.2).
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAsync = ref.watch(currentAdminProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final adminName = adminAsync.asData?.value?.name ?? 'Admin';
    final adminEmail = adminAsync.asData?.value?.email ?? '-';
    final todayLabel = DateFormat('EEEE, d MMM yyyy', 'id_ID')
        .format(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async {
            ref.invalidate(currentAdminProvider);
            ref.invalidate(dashboardSummaryProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
            children: [
              // Header Admin & Lonceng Perlu Tindakan
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _showAdminMenu(
                      context,
                      ref,
                      name: adminName,
                      email: adminEmail,
                    ),
                    child: InitialAvatar(name: adminName, radius: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          todayLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'Halo, $adminName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BellActionButton(
                    count: summaryAsync.asData?.value.needsActionCount ?? 0,
                    onTap: () => context.push('/perlu-tindakan'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kartu Info Gym (konfigurasi lokal)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.secondarySurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.fitness_center_rounded,
                          color: AppColors.accentWarm,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              GymConfig.gymName,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.accentCyan,
                                ),
                                SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    GymConfig.gymAddress,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              summaryAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.accentCyan,
                    ),
                  ),
                ),
                error: (err, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'Gagal memuat ringkasan Dashboard.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () =>
                              ref.invalidate(dashboardSummaryProvider),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (summary) => _DashboardBody(summary: summary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAdminMenu(
    BuildContext context,
    WidgetRef ref, {
    required String name,
    required String email,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  InitialAvatar(name: name, radius: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.textPrimary,
                  ),
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Keluar dari Aplikasi',
                      message:
                          'Anda yakin ingin logout dari akun admin GymFlow?',
                      confirmLabel: 'Logout',
                      isDanger: true,
                    );
                    if (confirmed) {
                      await ref
                          .read(authControllerProvider.notifier)
                          .signOut();
                    }
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BellActionButton extends StatelessWidget {
  const _BellActionButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: IconButton(
            onPressed: onTap,
            icon: const Icon(
              Icons.notifications_outlined,
              color: AppColors.textPrimary,
            ),
            tooltip: 'Perlu Tindakan',
          ),
        ),
        if (count > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryButton,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textOnPrimary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Grid 2x2 Metrik Member
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Total Member',
                value: '${summary.totalMembers}',
                subtitle: 'Terdaftar',
                icon: Icons.badge_outlined,
                accentColor: AppColors.accentCyan,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Member Aktif',
                value: '${summary.activeMembers}',
                subtitle: 'Membership aktif',
                icon: Icons.groups_outlined,
                accentColor: AppColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Segera Habis',
                value: '${summary.expiringSoonCount}',
                subtitle: 'Dalam 7 hari',
                icon: Icons.schedule_rounded,
                accentColor: AppColors.warning,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Kedaluwarsa',
                value: '${summary.expiredCount}',
                subtitle: 'Perlu perpanjang',
                icon: Icons.event_busy_outlined,
                accentColor: AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Kartu Pendapatan Bulan Ini & Check-in Hari Ini
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pendapatan Bulan Ini',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.format(summary.monthlyRevenue),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Check-in hari ini: ${summary.todayCheckInsCount} kunjungan',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.accentCyan,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.secondarySurface.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: AppColors.accentCyan,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Aksi Cepat (4 tombol penuh di atas navigasi bawah)
        const Text(
          'Aksi Cepat',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                icon: Icons.person_add_alt_1_outlined,
                label: 'Tambah Member',
                onTap: () => context.push('/member/tambah'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.payments_outlined,
                label: 'Bayar',
                onTap: () {
                  ref.read(transactionsTabIndexProvider.notifier).setIndex(0);
                  context.go('/transaksi');
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.calendar_today_outlined,
                label: 'Booking',
                onTap: () {
                  ref.read(scanTabIndexProvider.notifier).setIndex(3);
                  context.go('/scan');
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionButton(
                icon: Icons.history_rounded,
                label: 'Riwayat',
                onTap: () {
                  ref.read(scanTabIndexProvider.notifier).setIndex(1);
                  context.go('/scan');
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),

        // Menunggu Verifikasi
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Menunggu Verifikasi',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            StatusBadge(
              label: '${summary.pendingPayments.length} Menunggu',
              color: AppColors.accentWarm,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (summary.pendingPayments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Tidak ada pembayaran menunggu verifikasi.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ...summary.pendingPayments.take(3).map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      title: Text(
                        item.memberName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${item.methodLabel} · ${CurrencyFormatter.format(item.amount)}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () =>
                            context.push('/transaksi/detail/${item.paymentId}'),
                        child: Text(
                          item.method == 'cash' ? 'Verifikasi' : 'Detail',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 14),

        // Check-in Terbaru
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Check-in Terbaru',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: () {
                ref.read(scanTabIndexProvider.notifier).setIndex(1);
                context.go('/scan');
              },
              child: const Text(
                'Lihat Semua',
                style: TextStyle(color: AppColors.accentCyan),
              ),
            ),
          ],
        ),
        if (summary.recentCheckIns.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada aktivitas check-in.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: summary.recentCheckIns.map((ci) {
                final isSuccess = ci.result == 'success';
                return ListTile(
                  leading: InitialAvatar(name: ci.memberName, radius: 18),
                  title: Text(
                    ci.memberName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    isSuccess
                        ? 'Berhasil (${ci.method.toUpperCase()})'
                        : 'Ditolak: ${ci.reason ?? '-'}',
                    style: TextStyle(
                      fontSize: 12,
                      color: isSuccess
                          ? AppColors.textSecondary
                          : AppColors.danger,
                    ),
                  ),
                  trailing: Text(
                    DateFormatter.timeWib(ci.checkedInAt),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSuccess ? AppColors.accentCyan : AppColors.danger,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Icon(icon, size: 18, color: accentColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: accentColor == AppColors.accentCyan
                    ? AppColors.textPrimary
                    : accentColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.accentCyan, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
