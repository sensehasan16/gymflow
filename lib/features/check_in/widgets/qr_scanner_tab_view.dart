import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../members/providers/members_provider.dart';
import '../data/check_in_models.dart';
import '../providers/check_in_provider.dart';

/// Tampilan tab Scan QR Check-in sesuai desain `qr_scanner/screen.png` & PRD 5.9.
class QrScannerTabView extends ConsumerStatefulWidget {
  const QrScannerTabView({super.key});

  @override
  ConsumerState<QrScannerTabView> createState() => _QrScannerTabViewState();
}

class _QrScannerTabViewState extends ConsumerState<QrScannerTabView>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final TextEditingController _manualCodeController = TextEditingController();
  late final AnimationController _scanLineController;

  bool _isProcessing = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncScanLineAnimation();
  }

  void _syncScanLineAnimation() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion || _isProcessing) {
      if (_scanLineController.isAnimating) {
        _scanLineController.stop();
      }
    } else if (!_scanLineController.isAnimating) {
      _scanLineController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _scanLineController.stop();
    _scanLineController.dispose();
    _scannerController.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleQrDetected(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final token = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (token == null || token.isEmpty) return;

    await _executeCheckIn(identifier: token, method: 'qr');
  }

  Future<void> _handleManualCheckIn() async {
    final code = _manualCodeController.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan kode member terlebih dahulu.')),
      );
      return;
    }

    final repo = ref.read(checkInRepositoryProvider);
    if (repo == null) return;

    setState(() => _isProcessing = true);
    try {
      final member = await repo.lookupMemberByCode(code);
      if (!mounted) return;

      if (member == null) {
        // Jika tidak ditemukan, tetap teruskan ke RPC agar penolakan tercatat rapi
        await _executeCheckIn(identifier: code, method: 'manual');
        return;
      }

      setState(() => _isProcessing = false);
      final confirmed = await showConfirmDialog(
        context,
        title: 'Konfirmasi Check-in Manual',
        message: 'Catat check-in untuk ${member.name} (${member.code})?',
        confirmLabel: 'Konfirmasi Check-in',
      );
      if (!confirmed || !mounted) return;

      await _executeCheckIn(identifier: member.code, method: 'manual');
      _manualCodeController.clear();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memeriksa kode member: $e')),
      );
    }
  }

  Future<void> _executeCheckIn({
    required String identifier,
    required String method,
  }) async {
    final repo = ref.read(checkInRepositoryProvider);
    if (repo == null) return;

    _scanLineController.stop();
    setState(() => _isProcessing = true);
    try {
      final CheckInResult result = await repo.performCheckIn(
        identifier: identifier,
        method: method,
      );

      ref.invalidate(checkInHistoryProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (result.memberId != null) {
        ref.invalidate(memberDetailProvider(result.memberId!));
      }

      if (!mounted) return;
      await context.push(
        result.success ? '/scan/berhasil' : '/scan/ditolak',
        extra: result,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses check-in: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        _syncScanLineAnimation();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 118),
      children: [
        // Kartu Kamera Scanner
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pemindai Kamera QR',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        await _scannerController.toggleTorch();
                        if (mounted) {
                          setState(() => _torchOn = !_torchOn);
                        }
                      },
                      icon: Icon(
                        _torchOn
                            ? Icons.flashlight_on_rounded
                            : Icons.flashlight_off_rounded,
                        color: _torchOn
                            ? AppColors.primaryButton
                            : AppColors.accentCyan,
                      ),
                      tooltip: 'Lampu Kilat',
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 250,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MobileScanner(
                          controller: _scannerController,
                          onDetect: _handleQrDetected,
                          errorBuilder: (context, error) {
                            return Container(
                              color: AppColors.background,
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.qr_code_scanner_rounded,
                                    size: 46,
                                    color: AppColors.accentWarm,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Kamera tidak tersedia (${error.errorCode.name}). Gunakan Input ID Manual di bawah.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        IgnorePointer(
                          child: Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: 175,
                                height: 175,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.accentCyan,
                                    width: 2.5,
                                  ),
                                ),
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child:
                                      Container(
                                            height: 2.5,
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.accentCyan,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.accentCyan
                                                      .withValues(alpha: 0.7),
                                                  blurRadius: 8,
                                                ),
                                              ],
                                            ),
                                          )
                                          .animate(
                                            controller: _scanLineController,
                                            autoPlay: false,
                                          )
                                          .moveY(
                                            begin: 12,
                                            end: 158,
                                            curve: Curves.easeInOut,
                                          ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_isProcessing)
                          Container(
                            color: AppColors.background.withValues(alpha: 0.72),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.accentCyan,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Arahkan kamera ke QR Code pada kartu digital member.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Kartu Input ID Manual (dengan konfirmasi nama member)
        Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Input ID Manual',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masukkan kode member (contoh: GF-0001) lalu konfirmasi nama.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _manualCodeController,
                        textCapitalization: TextCapitalization.characters,
                        onSubmitted: (_) => _handleManualCheckIn(),
                        decoration: const InputDecoration(
                          hintText: 'GF-0001',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: _isProcessing ? null : _handleManualCheckIn,
                      child: const Text('Cek ID'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
