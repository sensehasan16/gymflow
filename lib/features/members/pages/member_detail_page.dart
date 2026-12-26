import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../memberships/widgets/create_membership_sheet.dart';
import '../providers/members_provider.dart';

/// Halaman Detail Member sesuai desain `detail_member/screen.png` dan PRD 5.3.
class MemberDetailPage extends ConsumerWidget {
  const MemberDetailPage({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(memberDetailProvider(memberId));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                    tooltip: 'Kembali',
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Detail Member',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.edit_outlined,
                    onTap: () => context.push('/member/edit/$memberId'),
                    tooltip: 'Ubah Member',
                  ),
                ],
              ),
            ),
            Expanded(
              child: detailAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accentCyan),
                ),
                error: (_, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Gagal memuat detail member.'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () =>
                            ref.invalidate(memberDetailProvider(memberId)),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
                data: (detail) {
                  final member = detail.member;
                  return RefreshIndicator(
                    color: AppColors.accentCyan,
                    backgroundColor: AppColors.card,
                    onRefresh: () async =>
                        ref.invalidate(memberDetailProvider(memberId)),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        // Kartu Member Digital sesuai detail_member/screen.png
                        Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'GYMFLOW',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                        Text(
                                          'Kartu Member Digital',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    StatusBadge(
                                      label: member.statusLabel,
                                      color: member.statusColor,
                                      foregroundColor:
                                          member.statusForegroundColor,
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                            member.latestPlanName ??
                                                'Belum Ada Paket',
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
                                                : 'Aktifkan paket pada Tahap 6',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Kotak QR placeholder (diisi qr_flutter pada Tahap 8)
                                    Container(
                                      width: 84,
                                      height: 84,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.qr_code_2_rounded,
                                            size: 48,
                                            color: AppColors.background,
                                          ),
                                          Text(
                                            'Tahap 8',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.background,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),
                                _InfoRow(
                                  label: 'WhatsApp',
                                  value: '+${member.whatsapp}',
                                ),
                                _InfoRow(
                                  label: 'Jenis Kelamin',
                                  value: member.gender,
                                ),
                                if (member.address != null &&
                                    member.address!.isNotEmpty)
                                  _InfoRow(
                                    label: 'Alamat',
                                    value: member.address!,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Tombol Buat / Perpanjang Membership & Aktifkan / Nonaktifkan
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: member.isActive
                                    ? () => showCreateMembershipSheet(
                                        context,
                                        ref,
                                        preselectedMemberId: member.id,
                                        title: member.latestPlanName != null
                                            ? 'Perpanjang Membership'
                                            : 'Buat Membership Baru',
                                      )
                                    : null,
                                icon: const Icon(Icons.autorenew_rounded),
                                label: Text(
                                  member.latestPlanName != null
                                      ? 'Perpanjang'
                                      : 'Buat Paket',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                  backgroundColor: AppColors.card,
                                  side: BorderSide(
                                    color: member.isActive
                                        ? AppColors.danger
                                        : AppColors.success,
                                  ),
                                  foregroundColor: member.isActive
                                      ? AppColors.danger
                                      : AppColors.success,
                                ),
                                onPressed: () async {
                                  final nextActive = !member.isActive;
                                  final confirmed = await showConfirmDialog(
                                    context,
                                    title: nextActive
                                        ? 'Aktifkan Member'
                                        : 'Nonaktifkan Member',
                                    message: nextActive
                                        ? 'Member ${member.name} akan diaktifkan kembali.'
                                        : 'Member ${member.name} tidak akan bisa check-in setelah dinonaktifkan.',
                                    confirmLabel: nextActive
                                        ? 'Aktifkan'
                                        : 'Nonaktifkan',
                                    isDanger: !nextActive,
                                  );
                                  if (!confirmed) return;

                                  final repo = ref.read(
                                    membersRepositoryProvider,
                                  );
                                  if (repo == null) return;
                                  await repo.setMemberActive(
                                    member.id,
                                    nextActive,
                                  );
                                  ref.invalidate(
                                    memberDetailProvider(memberId),
                                  );
                                  ref.invalidate(membersListProvider);
                                  ref.invalidate(dashboardSummaryProvider);
                                },
                                icon: Icon(
                                  member.isActive
                                      ? Icons.block_rounded
                                      : Icons.check_circle_outline_rounded,
                                ),
                                label: Text(
                                  member.isActive ? 'Nonaktifkan' : 'Aktifkan',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        // Riwayat Membership
                        const Text(
                          'Riwayat Membership',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (detail.memberships.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text(
                                'Belum ada riwayat membership.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          )
                        else
                          ...detail.memberships.map(
                            (m) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: ListTile(
                                  title: Text(
                                    m.planName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    m.startDate != null && m.endDate != null
                                        ? '${DateFormatter.shortDate(m.startDate!)} – ${DateFormatter.shortDate(m.endDate!)}'
                                        : 'Menunggu aktivasi',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  trailing: StatusBadge(
                                    label: m.statusLabel,
                                    color: m.status == 'active'
                                        ? AppColors.success
                                        : AppColors.secondarySurface,
                                    foregroundColor: m.status == 'active'
                                        ? AppColors.textOnPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Riwayat Pembayaran
                        const Text(
                          'Riwayat Pembayaran',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (detail.payments.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text(
                                'Belum ada riwayat pembayaran.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          )
                        else
                          ...detail.payments.map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: ListTile(
                                  title: Text(
                                    CurrencyFormatter.format(p.amount),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${p.methodLabel} · ${DateFormatter.shortDate(p.createdAt)}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  trailing: StatusBadge(
                                    label: p.statusLabel,
                                    color: p.status == 'paid'
                                        ? AppColors.success
                                        : AppColors.accentWarm,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),

                        // Riwayat Check-in
                        const Text(
                          'Riwayat Check-in',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (detail.checkIns.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: Text(
                                'Belum ada riwayat check-in.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          )
                        else
                          ...detail.checkIns.map(
                            (ci) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                ),
                                child: ListTile(
                                  title: Text(
                                    DateFormatter.shortDate(ci.checkedInAt),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    ci.result == 'success'
                                        ? 'Berhasil (${ci.method.toUpperCase()})'
                                        : 'Ditolak: ${ci.reason ?? '-'}',
                                    style: TextStyle(
                                      color: ci.result == 'success'
                                          ? AppColors.textSecondary
                                          : AppColors.danger,
                                    ),
                                  ),
                                  trailing: Text(
                                    DateFormatter.timeWib(ci.checkedInAt),
                                    style: const TextStyle(
                                      color: AppColors.accentCyan,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
