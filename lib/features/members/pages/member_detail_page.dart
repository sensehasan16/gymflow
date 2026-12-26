import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../memberships/widgets/create_membership_sheet.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/widgets/whatsapp_preview_sheet.dart';
import '../data/member_models.dart';
import '../providers/members_provider.dart';
import '../widgets/card_saver_stub.dart'
    if (dart.library.io) '../widgets/card_saver_io.dart'
    if (dart.library.js_interop) '../widgets/card_saver_web.dart';
import '../widgets/member_digital_card.dart';

/// Halaman Detail Member sesuai desain `detail_member/screen.png` & PRD 5.3, 5.8.
class MemberDetailPage extends ConsumerStatefulWidget {
  const MemberDetailPage({super.key, required this.memberId});

  final String memberId;

  @override
  ConsumerState<MemberDetailPage> createState() => _MemberDetailPageState();
}

class _MemberDetailPageState extends ConsumerState<MemberDetailPage> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  bool _isBusy = false;

  Future<Uint8List?> _captureCardPng() async {
    final boundary = _cardBoundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _shareCard(MemberListItem member) async {
    setState(() => _isBusy = true);
    try {
      final bytes = await _captureCardPng();
      if (bytes == null) {
        throw Exception('Gagal merender gambar kartu.');
      }

      final file = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: 'Kartu_Member_${member.code}.png',
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          text:
              'Kartu Member Digital GymFlow - ${member.name} (${member.code})',
        ),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Plugin berbagi butuh rebuild penuh (stop lalu flutter run ulang), atau gunakan tombol Simpan Kartu.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membagikan kartu: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _saveCard(MemberListItem member) async {
    setState(() => _isBusy = true);
    try {
      final bytes = await _captureCardPng();
      if (bytes == null) {
        throw Exception('Gagal merender gambar kartu.');
      }

      final fileName = 'Kartu_Member_${member.code}.png';
      final savedName = await saveCardPng(bytes, fileName);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kartu disimpan: $savedName')),
      );
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Plugin penyimpanan butuh rebuild penuh (stop lalu flutter run ulang).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan kartu: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _regenerateQr(MemberListItem member) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Buat Ulang QR Code',
      message:
          'QR Code lama milik ${member.name} tidak akan berlaku lagi setelah dibuat ulang.',
      confirmLabel: 'Buat Ulang',
      isDanger: true,
    );
    if (!confirmed) return;

    final repo = ref.read(membersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.regenerateQr(member.id);
      ref.invalidate(memberDetailProvider(widget.memberId));
      ref.invalidate(membersListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR Code baru berhasil dibuat.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuat ulang QR: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _toggleQrActive(MemberListItem member) async {
    final next = !member.qrActive;
    final confirmed = await showConfirmDialog(
      context,
      title: next ? 'Aktifkan QR Code' : 'Nonaktifkan QR Code',
      message: next
          ? 'QR Code ${member.name} akan diaktifkan kembali.'
          : 'Member tidak dapat check-in menggunakan QR Code selama dinonaktifkan.',
      confirmLabel: next ? 'Aktifkan' : 'Nonaktifkan',
      isDanger: !next,
    );
    if (!confirmed) return;

    final repo = ref.read(membersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.setQrActive(member.id, next);
      ref.invalidate(memberDetailProvider(widget.memberId));
      ref.invalidate(membersListProvider);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(memberDetailProvider(widget.memberId));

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
                    onTap: () =>
                        context.push('/member/edit/${widget.memberId}'),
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
                        onPressed: () => ref.invalidate(
                          memberDetailProvider(widget.memberId),
                        ),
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
                        ref.invalidate(memberDetailProvider(widget.memberId)),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (member.isDailyPlanOnly)
                          Card(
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
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        member.name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      StatusBadge(
                                        label: member.statusLabel,
                                        color: member.statusColor,
                                        foregroundColor:
                                            member.statusForegroundColor,
                                      ),
                                    ],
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
                                  const Text(
                                    'Paket Harian (1 hari) tidak memerlukan kartu member digital.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          MemberDigitalCard(
                            member: member,
                            cardKey: _cardBoundaryKey,
                          ),

                        const SizedBox(height: 12),

                        // Informasi Kontak Member
                        Card(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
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

                        // Tombol WhatsApp & Simpan/Bagikan Kartu (kartu tidak tampil untuk paket 1 hari)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => showWhatsAppPreviewSheet(
                              context,
                              ref,
                              memberId: member.id,
                              memberName: member.name,
                              memberCode: member.code,
                              whatsapp: member.whatsapp,
                              planName: member.latestPlanName,
                              endDate: member.latestEndDate,
                              allowMemberCardTemplate: !member.isDailyPlanOnly,
                              initialTemplate: member.isDailyPlanOnly
                                  ? WhatsAppTemplateType.registration
                                  : WhatsAppTemplateType.memberCard,
                            ),
                            icon: const Icon(Icons.send_rounded),
                            label: const Text('Kirim WhatsApp'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (!member.isDailyPlanOnly) ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _shareCard(member),
                                  icon: const Icon(Icons.share_rounded),
                                  label: const Text('Bagikan Kartu'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _saveCard(member),
                                  icon: const Icon(Icons.download_rounded),
                                  label: const Text('Simpan Kartu'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Tombol Perpanjang & Buat Ulang QR
                        Row(
                          children: [
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final hasOngoingMembership = detail.memberships
                                      .any(
                                        (m) =>
                                            m.status == 'active' ||
                                            m.status == 'pending_payment',
                                      );
                                  final canBuyPackage =
                                      member.isActive && !hasOngoingMembership;
                                  return OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      shape: const StadiumBorder(),
                                      backgroundColor: AppColors.card,
                                    ),
                                    onPressed: canBuyPackage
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
                                      hasOngoingMembership
                                          ? 'Paket Aktif'
                                          : (member.latestPlanName != null
                                                ? 'Perpanjang'
                                                : 'Buat Paket'),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (!member.isDailyPlanOnly) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    backgroundColor: AppColors.card,
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _regenerateQr(member),
                                  icon: const Icon(Icons.qr_code_rounded),
                                  label: const Text('Buat Ulang QR'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Tombol Nonaktifkan QR & Nonaktifkan Member
                        Row(
                          children: [
                            if (!member.isDailyPlanOnly) ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    backgroundColor: AppColors.card,
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _toggleQrActive(member),
                                  icon: Icon(
                                    member.qrActive
                                        ? Icons.qr_code_2_outlined
                                        : Icons.qr_code_scanner_rounded,
                                  ),
                                  label: Text(
                                    member.qrActive
                                        ? 'Nonaktifkan QR'
                                        : 'Aktifkan QR',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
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
                                    memberDetailProvider(widget.memberId),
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
