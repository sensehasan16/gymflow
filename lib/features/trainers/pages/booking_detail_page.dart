import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/widgets/whatsapp_preview_sheet.dart';
import '../../payments/pages/midtrans_webview_page.dart';
import '../../reports/providers/reports_provider.dart';
import '../data/trainer_models.dart';
import '../providers/trainers_provider.dart';

/// Halaman Detail Booking Trainer: menampilkan seluruh tanggal, total, status booking,
/// metode pembayaran (Tunai / Midtrans Sandbox), Tandai Lunas (Tunai), atau Snap WebView + Cek Status.
class BookingDetailPage extends ConsumerStatefulWidget {
  const BookingDetailPage({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends ConsumerState<BookingDetailPage> {
  bool _isBusy = false;

  void _invalidateAll() {
    ref.invalidate(bookingDetailProvider(widget.bookingId));
    ref.invalidate(trainerBookingsProvider);
    ref.invalidate(trainersListProvider);
    ref.invalidate(reportSummaryProvider);
  }

  Future<void> _markPaid(TrainerBookingModel booking) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Tandai Lunas',
      message:
          'Konfirmasi pembayaran tunai sebesar ${CurrencyFormatter.format(booking.totalAmount!)} untuk booking ${booking.memberName}?',
      confirmLabel: 'Tandai Lunas',
    );
    if (!confirmed) return;

    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.markBookingPaid(booking.id);
      _invalidateAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran booking ditandai Lunas.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menandai lunas: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openMidtransSnap(TrainerBookingModel booking) async {
    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      var url = booking.paymentUrl;
      var orderId = booking.orderId;

      if (url == null || url.isEmpty) {
        final data = await repo.createBookingMidtransPayment(booking.id);
        url = data['payment_url'] as String?;
        orderId = data['order_id'] as String?;
        _invalidateAll();
      }

      if (!mounted || url == null || url.isEmpty) return;

      if (kIsWeb) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => MidtransWebViewPage(
              paymentUrl: url!,
              orderId: orderId ?? booking.displayOrderCode,
            ),
          ),
        );
      }

      // Setelah WebView ditutup, langsung sinkronkan status pembayaran
      if (mounted) {
        await _checkMidtransStatus(booking, silentIfPending: true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka pembayaran Midtrans: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _checkMidtransStatus(
    TrainerBookingModel booking, {
    bool silentIfPending = false,
  }) async {
    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      final result = await repo.checkBookingMidtransStatus(booking.id);
      _invalidateAll();
      if (!mounted) return;
      final status = result['status'] ?? 'pending';
      if (silentIfPending && status == 'pending') return;

      final String msg;
      if (status == 'paid') {
        msg = 'Pembayaran Midtrans berhasil! Booking berstatus Lunas.';
      } else {
        msg = result['message'] as String? ?? 'Status Midtrans: $status';
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted || silentIfPending) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengecek status Midtrans: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _updateStatus(
    TrainerBookingModel booking,
    String nextStatus,
  ) async {
    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.updateBookingStatus(booking.id, nextStatus);
      _invalidateAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(bookingDetailProvider(widget.bookingId));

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
                  const Text(
                    'Detail Booking Trainer',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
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
                      const Text('Gagal memuat detail booking.'),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () => ref.invalidate(
                          bookingDetailProvider(widget.bookingId),
                        ),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
                data: (booking) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Kartu Ringkasan Status & Biaya
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  StatusBadge(
                                    label: booking.statusLabel,
                                    color: booking.statusColor,
                                    foregroundColor:
                                        booking.statusForegroundColor,
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: booking.paymentStatusLabel,
                                    color: booking.paymentStatusColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                booking.hasRecordedPrice
                                    ? CurrencyFormatter.format(
                                        booking.totalAmount!,
                                      )
                                    : 'Harga belum dicatat',
                                style: TextStyle(
                                  fontSize: booking.hasRecordedPrice ? 28 : 18,
                                  fontWeight: FontWeight.w800,
                                  color: booking.hasRecordedPrice
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                              if (booking.sessionPrice != null &&
                                  booking.sessionPrice! > 0) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '${booking.dates.length} sesi × ${CurrencyFormatter.format(booking.sessionPrice!)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.accentCyan,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              if (booking.paidAt != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Lunas pada ${DateFormatter.shortDate(booking.paidAt!)} · ${DateFormatter.timeWib(booking.paidAt!)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.success,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Info Trainer, Member, & Metode Pembayaran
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
                                children: [
                                  InitialAvatar(
                                    name: booking.trainerName,
                                    radius: 22,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          booking.trainerName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          'Member: ${booking.memberName} (${booking.memberCode})',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              _RowItem(
                                label: 'Jam Sesi',
                                value: booking.timeRange,
                              ),
                              const SizedBox(height: 8),
                              _RowItem(
                                label: 'Metode Pembayaran',
                                value: booking.paymentMethodLabel,
                                valueColor: AppColors.accentCyan,
                              ),
                              if (booking.orderId != null &&
                                  booking.orderId!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _RowItem(
                                  label: 'Order ID Midtrans',
                                  value: booking.orderId!,
                                ),
                              ],
                              if (booking.paymentType != null &&
                                  booking.paymentType!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _RowItem(
                                  label: 'Kanal Midtrans',
                                  value: booking.paymentType!,
                                ),
                              ],
                              if (booking.notes != null &&
                                  booking.notes!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                _RowItem(
                                  label: 'Catatan',
                                  value: booking.notes!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Semua Tanggal Sesi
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
                              Text(
                                'Semua Tanggal Sesi (${booking.dates.length} hari)',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              ...booking.dates.map(
                                (d) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.event_available_rounded,
                                        size: 16,
                                        color: AppColors.accentCyan,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        DateFormatter.fullDate(d),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Tombol Pembayaran Tunai: Tandai Lunas
                      if (booking.canMarkPaid) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            shape: const StadiumBorder(),
                            minimumSize: const Size.fromHeight(50),
                          ),
                          onPressed: _isBusy ? null : () => _markPaid(booking),
                          icon: const Icon(Icons.payments_outlined),
                          label: const Text('Tandai Lunas (Tunai)'),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Tombol Pembayaran Non-tunai: Midtrans Snap WebView + Cek Status
                      if (booking.canPayWithMidtrans) ...[
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            shape: const StadiumBorder(),
                            minimumSize: const Size.fromHeight(50),
                          ),
                          onPressed: _isBusy
                              ? null
                              : () => _openMidtransSnap(booking),
                          icon: const Icon(Icons.payment_rounded),
                          label: Text(
                            booking.paymentUrl != null
                                ? 'Buka Pembayaran Midtrans'
                                : 'Buat & Buka Pembayaran Midtrans',
                          ),
                        ),
                        if (booking.orderId != null) ...[
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _isBusy
                                ? null
                                : () => _checkMidtransStatus(booking),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Cek Status Midtrans'),
                          ),
                        ],
                        const SizedBox(height: 10),
                      ],

                      // Aksi Status Booking
                      if (booking.status == 'pending') ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: _isBusy
                                    ? null
                                    : () => _updateStatus(booking, 'approved'),
                                child: const Text('Setujui'),
                              ),
                            ),
                            if (booking.canCancelOrReject) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () =>
                                            _updateStatus(booking, 'rejected'),
                                  child: const Text('Tolak'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                      ] else if (booking.status == 'approved') ...[
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: _isBusy
                                    ? null
                                    : () => _updateStatus(booking, 'completed'),
                                child: const Text('Tandai Selesai'),
                              ),
                            ),
                            if (booking.canCancelOrReject) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    foregroundColor: AppColors.danger,
                                    side: const BorderSide(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () =>
                                            _updateStatus(booking, 'cancelled'),
                                  child: const Text('Batalkan'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (booking.memberWhatsapp.isNotEmpty)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            final datesText = booking.dates
                                .map(DateFormatter.shortDate)
                                .join(', ');
                            final totalText = booking.hasRecordedPrice
                                ? CurrencyFormatter.format(booking.totalAmount!)
                                : '-';
                            showWhatsAppPreviewSheet(
                              context,
                              ref,
                              memberId: booking.memberId,
                              memberName: booking.memberName,
                              memberCode: booking.memberCode,
                              whatsapp: booking.memberWhatsapp,
                              allowMemberCardTemplate: false,
                              initialTemplate:
                                  WhatsAppTemplateType.trainerBooking,
                              customMessage:
                                  'Halo ${booking.memberName}, jadwal sesi latihan Anda bersama ${booking.trainerName} '
                                  'pada tanggal $datesText pukul ${booking.timeRange} '
                                  'berstatus ${booking.statusLabel} (Total: $totalText · ${booking.paymentMethodLabel} · ${booking.paymentStatusLabel}).',
                            );
                          },
                          icon: const Icon(Icons.send_rounded),
                          label: const Text('Kirim Jadwal via WhatsApp'),
                        ),
                    ],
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

class _RowItem extends StatelessWidget {
  const _RowItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
