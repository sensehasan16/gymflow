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
import '../../../shared/widgets/status_badge.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../members/providers/members_provider.dart';
import '../../memberships/providers/memberships_provider.dart';
import '../data/payment_models.dart';
import '../providers/payments_provider.dart';
import 'midtrans_webview_page.dart';

/// Halaman Detail Transaksi sesuai desain `detail_transaksi/screen.png` & PRD 5.6–5.7.
class TransactionDetailPage extends ConsumerStatefulWidget {
  const TransactionDetailPage({super.key, required this.paymentId});

  final String paymentId;

  @override
  ConsumerState<TransactionDetailPage> createState() =>
      _TransactionDetailPageState();
}

class _TransactionDetailPageState extends ConsumerState<TransactionDetailPage> {
  bool _isBusy = false;

  void _invalidateRelated(PaymentRecord payment) {
    ref.invalidate(paymentDetailProvider(widget.paymentId));
    ref.invalidate(paymentsListProvider);
    ref.invalidate(membershipsListProvider);
    ref.invalidate(membersListProvider);
    ref.invalidate(dashboardSummaryProvider);
    if (payment.memberId.isNotEmpty) {
      ref.invalidate(memberDetailProvider(payment.memberId));
    }
  }

  Future<void> _verifyCash(PaymentRecord payment) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Verifikasi Lunas',
      message:
          'Konfirmasi pembayaran tunai ${CurrencyFormatter.format(payment.amount)} untuk ${payment.memberName}? Membership akan langsung aktif.',
      confirmLabel: 'Verifikasi Lunas',
    );
    if (!ok) return;

    final repo = ref.read(paymentsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.verifyCashPayment(paymentId: payment.id, action: 'paid');
      _invalidateRelated(payment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembayaran lunas dan membership diaktifkan.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memverifikasi pembayaran: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _rejectPayment(PaymentRecord payment) async {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Text(
          'Tolak Transaksi',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: reasonController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alasan Penolakan (wajib)',
              hintText: 'Contoh: Nominal tidak sesuai',
            ),
            validator: (v) => (v ?? '').trim().isEmpty
                ? 'Alasan penolakan wajib diisi.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.textPrimary,
            ),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(ctx).pop(reasonController.text.trim());
              }
            },
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    if (reason == null || reason.isEmpty) return;
    final repo = ref.read(paymentsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.verifyCashPayment(
        paymentId: payment.id,
        action: 'rejected',
        rejectReason: reason,
      );
      _invalidateRelated(payment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi ditolak dan membership dibatalkan.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menolak transaksi: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _cancelPayment(PaymentRecord payment) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Batalkan Transaksi',
      message: 'Transaksi dan membership terkait akan berstatus dibatalkan.',
      confirmLabel: 'Batalkan',
      isDanger: true,
    );
    if (!ok) return;

    final repo = ref.read(paymentsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      await repo.verifyCashPayment(paymentId: payment.id, action: 'cancelled');
      _invalidateRelated(payment);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi dibatalkan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membatalkan transaksi: $e')),
      );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _createSnapAndOpen(PaymentRecord payment) async {
    final repo = ref.read(paymentsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      var url = payment.paymentUrl;
      var orderId = payment.orderId;

      if (url == null || url.isEmpty) {
        final data = await repo.createMidtransPayment(payment.id);
        url = data['payment_url'] as String?;
        orderId = data['order_id'] as String?;
        _invalidateRelated(payment);
      }

      if (!mounted || url == null || url.isEmpty) return;

      if (kIsWeb) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => MidtransWebViewPage(
              paymentUrl: url!,
              orderId: orderId ?? payment.displayCode,
            ),
          ),
        );
      }

      // Setelah WebView ditutup, langsung sinkronkan status pembayaran
      if (mounted) {
        await _checkMidtransStatus(payment, silentIfPending: true);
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
    PaymentRecord payment, {
    bool silentIfPending = false,
  }) async {
    final repo = ref.read(paymentsRepositoryProvider);
    if (repo == null) return;

    setState(() => _isBusy = true);
    try {
      final result = await repo.checkMidtransStatus(payment.id);
      _invalidateRelated(payment);
      if (!mounted) return;
      final status = result['status'] ?? 'pending';
      if (silentIfPending && status == 'pending') return;
      final msg = result['message'] as String? ?? 'Status Midtrans: $status';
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

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(paymentDetailProvider(widget.paymentId));

    return Scaffold(
      body: SafeArea(
        child: detailAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.accentCyan),
          ),
          error: (_, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Gagal memuat detail transaksi.'),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () =>
                      ref.invalidate(paymentDetailProvider(widget.paymentId)),
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
          data: (payment) {
            return Column(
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Detail Transaksi',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              payment.displayCode,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentCyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Kartu Ringkasan Nominal
                      Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 22,
                          ),
                          child: Column(
                            children: [
                              StatusBadge(
                                label: payment.statusLabel,
                                color: payment.statusColor,
                                foregroundColor: payment.statusForegroundColor,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                CurrencyFormatter.format(payment.amount),
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${DateFormatter.shortDate(payment.createdAt)} · ${DateFormatter.timeWib(payment.createdAt)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Kartu Rincian Pembayaran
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
                              const Text(
                                'Rincian Pembayaran',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _DetailRow(
                                label: 'Member',
                                value:
                                    '${payment.memberName} (${payment.memberCode})',
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Paket',
                                value: payment.planName,
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Metode',
                                value: payment.methodLabel,
                                valueColor: AppColors.accentCyan,
                              ),
                              if (payment.reference != null &&
                                  payment.reference!.isNotEmpty) ...[
                                const Divider(height: 20),
                                _DetailRow(
                                  label: 'No. Referensi',
                                  value: payment.reference!,
                                ),
                              ],
                              if (payment.paymentType != null) ...[
                                const Divider(height: 20),
                                _DetailRow(
                                  label: 'Kanal Midtrans',
                                  value: payment.paymentType!,
                                ),
                              ],
                              if (payment.rejectReason != null &&
                                  payment.rejectReason!.isNotEmpty) ...[
                                const Divider(height: 20),
                                _DetailRow(
                                  label: 'Alasan Ditolak',
                                  value: payment.rejectReason!,
                                  valueColor: AppColors.danger,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol Aksi Bawah (Tunai vs Midtrans)
                if (payment.status == 'pending')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (payment.method == 'cash') ...[
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size.fromHeight(50),
                            ),
                            onPressed: _isBusy
                                ? null
                                : () => _verifyCash(payment),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Verifikasi Lunas'),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _rejectPayment(payment),
                                  child: const Text('Tolak Transaksi'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: _isBusy
                                      ? null
                                      : () => _cancelPayment(payment),
                                  child: const Text('Batalkan'),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          // Midtrans: buka Snap di dalam aplikasi (WebView) + Cek Status
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size.fromHeight(50),
                            ),
                            onPressed: _isBusy
                                ? null
                                : () => _createSnapAndOpen(payment),
                            icon: const Icon(Icons.payment_rounded),
                            label: Text(
                              payment.paymentUrl != null
                                  ? 'Buka Pembayaran Midtrans'
                                  : 'Buat & Buka Pembayaran',
                            ),
                          ),
                          if (payment.orderId != null) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                shape: const StadiumBorder(),
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: _isBusy
                                  ? null
                                  : () => _checkMidtransStatus(payment),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Cek Status'),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
