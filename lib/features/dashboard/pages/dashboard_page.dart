import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/providers/supabase_provider.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/scale_tap.dart';
import '../../../shared/widgets/shimmer_loading.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../splash/pages/splash_page.dart';
import '../data/dashboard_models.dart';
import '../providers/dashboard_provider.dart';
import '../providers/gym_settings_provider.dart';
import '../widgets/gym_settings_sheet.dart';

/// Halaman Dashboard admin sesuai desain `dashboard/screen.png` dan PRD 5.2.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAsync = ref.watch(currentAdminProvider);
    ref.watch(authStateChangesProvider);
    final sessionUser = ref.watch(supabaseClientProvider)?.auth.currentUser;
    final metaName =
        (sessionUser?.userMetadata?['name'] ??
                sessionUser?.userMetadata?['full_name'] ??
                '')
            .toString()
            .trim();
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final gymSettingsAsync = ref.watch(gymSettingsProvider);
    final gymSettings = gymSettingsAsync.asData?.value;
    final displayGymName = gymSettings?.gymName ?? GymConfig.gymName;
    final displayGymAddress = gymSettings?.gymAddress ?? GymConfig.gymAddress;
    final customBannerBytes = gymSettings?.bannerBytes;
    final rawAdminName = adminAsync.asData?.value?.name.trim() ?? '';
    final resolvedAdminName = rawAdminName.isNotEmpty ? rawAdminName : metaName;
    final adminName = resolvedAdminName.isNotEmpty
        ? resolvedAdminName
        : 'Admin';
    final adminEmail =
        adminAsync.asData?.value?.email ?? sessionUser?.email ?? '-';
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
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 118),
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
                            fontSize: 20,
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

              // Kartu Info Gym dengan foto banner di atas (tanpa badge Buka)
              Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 145,
                      width: double.infinity,
                      child: customBannerBytes != null
                          ? Image.memory(
                              customBannerBytes,
                              fit: BoxFit.cover,
                            )
                          : Image.asset(
                              'assets/images/gym_banner_dashboard.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.secondarySurface,
                                child: const Center(
                                  child: Icon(
                                    Icons.fitness_center_rounded,
                                    size: 40,
                                    color: AppColors.accentWarm,
                                  ),
                                ),
                              ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayGymName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
                                color: AppColors.accentCyan,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  displayGymAddress,
                                  style: const TextStyle(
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
              const SizedBox(height: 14),

              summaryAsync.when(
                loading: () => const DashboardShimmer(),
                error: (_, _) => Card(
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
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showGymSettingsSheet(context, ref);
                  },
                  icon: const Icon(
                    Icons.storefront_outlined,
                    color: AppColors.accentCyan,
                  ),
                  label: const Text('Pengaturan Tempat Gym'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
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
            child: Builder(
              builder: (context) {
                final badge = Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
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
                );
                if (MediaQuery.disableAnimationsOf(context)) return badge;
                return badge
                    .animate(key: ValueKey('bell_badge_$count'))
                    .scale(
                      begin: const Offset(0.75, 0.75),
                      end: const Offset(1.18, 1.18),
                      duration: 240.ms,
                      curve: Curves.easeOut,
                    )
                    .then()
                    .scale(
                      begin: const Offset(1.18, 1.18),
                      end: const Offset(1.0, 1.0),
                      duration: 220.ms,
                      curve: Curves.easeInOut,
                    );
              },
            ),
          ),
      ],
    );
  }
}

class _DashboardBody extends ConsumerStatefulWidget {
  const _DashboardBody({required this.summary});

  final DashboardSummary summary;

  @override
  ConsumerState<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends ConsumerState<_DashboardBody> {
  static bool _hasAnimatedOnce = false;
  bool _shouldPlayEntrance = false;
  bool _entranceEvaluated = false;

  void _evaluateEntrance(bool splashCompleted) {
    if (_entranceEvaluated || !splashCompleted) return;
    _entranceEvaluated = true;
    _shouldPlayEntrance = !_hasAnimatedOnce;
    _hasAnimatedOnce = true;
  }

  Widget _animateCard(Widget child, int index, bool play) {
    if (!play) return child;
    return child
        .animate(delay: Duration(milliseconds: 80 * index))
        .fadeIn(duration: 350.ms, curve: Curves.easeOut)
        .slideY(
          begin: 0.14,
          end: 0,
          duration: 350.ms,
          curve: Curves.easeOutCubic,
        );
  }

  @override
  Widget build(BuildContext context) {
    final splashCompleted = ref.watch(splashCompletedProvider);
    _evaluateEntrance(splashCompleted);

    final summary = widget.summary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final play = splashCompleted && _shouldPlayEntrance && !reduceMotion;

    // Saat splash masih menyusut ke banner, sembunyikan kartu bawah sementara
    // agar kartu statistik & pendapatan muncul bergantian tepat setelah banner selesai.
    if (!splashCompleted && !reduceMotion) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Grid 2x2 Metrik Member sesuai dashboard/screen.png
        Row(
          children: [
            Expanded(
              child: _animateCard(
                _StatCard(
                  label: 'Total Member',
                  value: '${summary.totalMembers}',
                  subtitle: 'Terdaftar',
                  icon: Icons.badge_outlined,
                  iconColor: AppColors.accentCyan,
                  valueColor: AppColors.textPrimary,
                ),
                0,
                play,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _animateCard(
                _StatCard(
                  label: 'Member Aktif',
                  value: '${summary.activeMembers}',
                  subtitle: 'Membership aktif',
                  icon: Icons.groups_outlined,
                  iconColor: AppColors.success,
                  valueColor: AppColors.textPrimary,
                ),
                1,
                play,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _animateCard(
                _StatCard(
                  label: 'Segera Habis',
                  value: '${summary.expiringSoonCount}',
                  subtitle: 'Dalam 7 hari',
                  icon: Icons.schedule_rounded,
                  iconColor: AppColors.warning,
                  valueColor: AppColors.accentWarm,
                ),
                2,
                play,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _animateCard(
                _StatCard(
                  label: 'Kedaluwarsa',
                  value: '${summary.expiredCount}',
                  subtitle: 'Perlu perpanjang',
                  icon: Icons.event_busy_outlined,
                  iconColor: AppColors.danger,
                  valueColor: AppColors.danger,
                ),
                3,
                play,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Kartu Pendapatan Bulan Ini (tanpa target bulanan)
        _animateCard(
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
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
                        if (play)
                          Animate().custom(
                            duration: 600.ms,
                            curve: Curves.easeOutCubic,
                            builder: (context, value, _) => Text(
                              CurrencyFormatter.format(
                                (summary.monthlyRevenue * value).round(),
                              ),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else
                          Text(
                            CurrencyFormatter.format(summary.monthlyRevenue),
                            style: const TextStyle(
                              fontSize: 24,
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
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.secondarySurface.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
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
          4,
          play,
        ),
        const SizedBox(height: 22),

        // Aksi Cepat (4 tombol penuh di atas navigasi bawah)
        const Text(
          'Aksi Cepat',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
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
                  ref.read(transactionsTabIndexProvider.notifier).setIndex(3);
                  context.go('/transaksi');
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
        const SizedBox(height: 24),

        // Menunggu Verifikasi
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Menunggu Verifikasi',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.memberName,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.methodLabel} · ${CurrencyFormatter.format(item.amount)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size(0, 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                            ),
                            onPressed: () => context.push(
                              '/transaksi/detail/${item.paymentId}',
                            ),
                            child: Text(
                              item.method == 'cash' ? 'Verifikasi' : 'Detail',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 16),

        // Check-in Terbaru
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Check-in Terbaru',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () {
                ref.read(scanTabIndexProvider.notifier).setIndex(1);
                context.go('/scan');
              },
              child: const Text(
                'Lihat Semua',
                style: TextStyle(
                  color: AppColors.accentCyan,
                  fontWeight: FontWeight.w700,
                ),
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Column(
              children: List.generate(summary.recentCheckIns.length, (index) {
                final ci = summary.recentCheckIns[index];
                final isSuccess = ci.result == 'success';
                return Column(
                  children: [
                    ListTile(
                      leading: InitialAvatar(name: ci.memberName, radius: 20),
                      title: Text(
                        ci.memberName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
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
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isSuccess
                              ? AppColors.accentCyan
                              : AppColors.danger,
                        ),
                      ),
                    ),
                    if (index < summary.recentCheckIns.length - 1)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                  ],
                );
              }),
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
    required this.iconColor,
    required this.valueColor,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                Icon(icon, size: 18, color: iconColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: valueColor,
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
    return ScaleTap(
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.secondarySurface.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.accentCyan, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
