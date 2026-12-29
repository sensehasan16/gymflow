import 'dart:async';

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
  const QrScannerTabView({
    super.key,
    this.isTabActive = true,
  });

  /// Bernilai `true` hanya ketika tab atas "Scan QR" sedang dipilih.
  final bool isTabActive;

  @override
  ConsumerState<QrScannerTabView> createState() => _QrScannerTabViewState();
}

class _QrScannerTabViewState extends ConsumerState<QrScannerTabView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final MobileScannerController _scannerController = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );
  final TextEditingController _manualCodeController = TextEditingController();
  late final AnimationController _scanLineController;

  GoRouterDelegate? _routerDelegate;
  Timer? _startTimer;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;
  CameraFacing _cameraFacing = CameraFacing.back;
  bool _initialAttachDone = false;
  bool _triedFrontFallback = false;
  bool _isStartingCamera = false;
  bool _isProcessing = false;
  String? _startExceptionText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _scannerController.addListener(_onScannerStateChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScannerLifecycle();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newDelegate = GoRouter.maybeOf(context)?.routerDelegate;
    if (!identical(_routerDelegate, newDelegate)) {
      _routerDelegate?.removeListener(_onRouteChanged);
      _routerDelegate = newDelegate;
      _routerDelegate?.addListener(_onRouteChanged);
    }
    _syncScanLineAnimation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScannerLifecycle();
    });
  }

  @override
  void didUpdateWidget(covariant QrScannerTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isTabActive != widget.isTabActive) {
      _syncScannerLifecycle(forceRetryOnActivate: widget.isTabActive);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    switch (state) {
      case AppLifecycleState.resumed:
        _syncScannerLifecycle();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // Jangan memutus proses request permission yang sedang berlangsung.
        if (_scannerController.value.isRunning && !_isStartingCamera) {
          unawaited(_stopScanner());
        }
        _syncScanLineAnimation();
    }
  }

  void _onRouteChanged() {
    if (!mounted) return;
    _syncScannerLifecycle();
  }

  void _onScannerStateChanged() {
    if (!mounted) return;
    _syncScanLineAnimation();
  }

  bool get _isOnScanRoute {
    final delegate = _routerDelegate;
    if (delegate == null) return true;
    final currentConfig = delegate.currentConfiguration;
    if (currentConfig.isEmpty) return true;
    return currentConfig.uri.path == '/scan';
  }

  bool get _shouldRunScanner =>
      mounted &&
      widget.isTabActive &&
      _isOnScanRoute &&
      !_isProcessing &&
      _lifecycleState == AppLifecycleState.resumed;

  void _syncScannerLifecycle({bool forceRetryOnActivate = false}) {
    if (!mounted) return;
    if (_shouldRunScanner) {
      _scheduleStartScanner(forceRetry: forceRetryOnActivate);
    } else {
      _startTimer?.cancel();
      _startTimer = null;
      unawaited(_stopScanner());
    }
    _syncScanLineAnimation();
  }

  void _scheduleStartScanner({bool forceRetry = false}) {
    if (!_shouldRunScanner) return;
    if (_isStartingCamera ||
        _scannerController.value.isStarting ||
        _scannerController.value.isRunning) {
      return;
    }
    // Hindari loop otomatis bila sebelumnya gagal/izin ditolak, kecuali user menekan Coba Lagi / aktifkan tab.
    if (!forceRetry &&
        (_scannerController.value.error != null ||
            _startExceptionText != null)) {
      return;
    }

    _startTimer?.cancel();
    // Beri jeda singkat pada start pertama agar _initializeController() milik MobileScanner
    // selesai menjalankan stop(force: true) di debug mode tanpa balapan channel.
    final delay = _initialAttachDone
        ? Duration.zero
        : const Duration(milliseconds: 180);
    _startTimer = Timer(delay, () {
      _initialAttachDone = true;
      unawaited(_startScanner(forceRetry: forceRetry));
    });
  }

  Future<void> _startScanner({bool forceRetry = false}) async {
    if (!mounted || !_shouldRunScanner) return;
    if (_isStartingCamera ||
        _scannerController.value.isStarting ||
        _scannerController.value.isRunning) {
      return;
    }
    if (!forceRetry &&
        (_scannerController.value.error != null ||
            _startExceptionText != null)) {
      return;
    }

    setState(() {
      _isStartingCamera = true;
      if (forceRetry) {
        _startExceptionText = null;
      }
    });

    try {
      await _scannerController.start(cameraDirection: _cameraFacing);

      // Pada emulator (mis. MuMu Android 15) kadang hanya webcam/kamera depan yang aktif.
      // Jika kamera belakang gagal bukan karena izin ditolak, coba otomatis kamera depan sekali.
      final firstError = _scannerController.value.error;
      if (mounted &&
          _shouldRunScanner &&
          !_triedFrontFallback &&
          _cameraFacing == CameraFacing.back &&
          firstError != null &&
          firstError.errorCode != MobileScannerErrorCode.permissionDenied) {
        _triedFrontFallback = true;
        _cameraFacing = CameraFacing.front;
        await _scannerController.start(cameraDirection: _cameraFacing);
      }
    } on MobileScannerException catch (e) {
      if (mounted) {
        setState(() {
          _startExceptionText = _describeScannerError(e);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _startExceptionText = 'Gagal memulai kamera: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isStartingCamera = false);
        _syncScanLineAnimation();
      }
    }
  }

  Future<void> _stopScanner() async {
    _startTimer?.cancel();
    _startTimer = null;
    if (_scanLineController.isAnimating) {
      _scanLineController.stop();
    }
    if (!_scannerController.value.isInitialized ||
        !_scannerController.value.isRunning) {
      return;
    }
    try {
      await _scannerController.stop();
    } catch (_) {
      // Abaikan error saat menghentikan sesi kamera yang sudah dilepas.
    }
  }

  Future<void> _switchCameraFacing() async {
    final nextFacing = _cameraFacing == CameraFacing.back
        ? CameraFacing.front
        : CameraFacing.back;
    setState(() {
      _cameraFacing = nextFacing;
      _triedFrontFallback = true;
      _startExceptionText = null;
    });
    await _stopScanner();
    if (mounted) {
      await _startScanner(forceRetry: true);
    }
  }

  void _syncScanLineAnimation() {
    if (!mounted) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final scannerValue = _scannerController.value;
    final canAnimate =
        !reduceMotion &&
        !_isProcessing &&
        _shouldRunScanner &&
        scannerValue.isInitialized &&
        scannerValue.isRunning &&
        scannerValue.error == null &&
        _startExceptionText == null;

    if (!canAnimate) {
      if (_scanLineController.isAnimating) {
        _scanLineController.stop();
      }
    } else if (!_scanLineController.isAnimating) {
      _scanLineController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _routerDelegate?.removeListener(_onRouteChanged);
    _scannerController.removeListener(_onScannerStateChanged);
    _scanLineController.stop();
    _scanLineController.dispose();
    unawaited(_scannerController.dispose());
    _manualCodeController.dispose();
    super.dispose();
  }

  String _describeScannerError(MobileScannerException error) {
    final detailMsg = (error.errorDetails?.message ?? '').trim();
    final detailSuffix = detailMsg.isNotEmpty ? '\nDetail: $detailMsg' : '';

    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Izin kamera ditolak. Aktifkan izin Kamera untuk GymFlow di Pengaturan Android lalu ketuk Coba Lagi.$detailSuffix';
      case MobileScannerErrorCode.unsupported:
        return 'Perangkat atau emulator ini belum mendukung pemindaian kamera (${error.errorCode.name}).$detailSuffix';
      case MobileScannerErrorCode.controllerAlreadyInitialized:
      case MobileScannerErrorCode.controllerInitializing:
        return 'Sesi kamera sedang disiapkan (${error.errorCode.name}). Ketuk Coba Lagi.$detailSuffix';
      case MobileScannerErrorCode.controllerDisposed:
      case MobileScannerErrorCode.controllerUninitialized:
      case MobileScannerErrorCode.controllerNotAttached:
        return 'Controller kamera belum siap (${error.errorCode.name}). Ketuk Coba Lagi.$detailSuffix';
      case MobileScannerErrorCode.genericError:
        return 'Kamera tidak dapat dibuka di perangkat/emulator (${error.errorCode.name}). Pastikan kamera virtual/webcam di MuMu aktif atau coba Ganti Kamera.$detailSuffix';
    }
  }

  Widget _buildErrorPanel(String message) {
    return ColoredBox(
      color: AppColors.background,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.videocam_off_outlined,
                  size: 40,
                  color: AppColors.accentWarm,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: _isStartingCamera
                          ? null
                          : () => _startScanner(forceRetry: true),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text(
                        'Coba Lagi',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: _isStartingCamera ? null : _switchCameraFacing,
                      icon: const Icon(
                        Icons.cameraswitch_outlined,
                        size: 16,
                        color: AppColors.accentCyan,
                      ),
                      label: Text(
                        _cameraFacing == CameraFacing.back
                            ? 'Kamera Depan'
                            : 'Kamera Belakang',
                        style: const TextStyle(fontSize: 12),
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

  Widget _buildPlaceholderPanel({required bool isStarting}) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isStarting) ...[
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.accentCyan,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Menyiapkan kamera pemindai...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ] else ...[
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 40,
                  color: AppColors.accentCyan,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Kamera pemindai sedang dijeda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: () => _startScanner(forceRetry: true),
                  icon: const Icon(Icons.videocam_outlined, size: 16),
                  label: const Text(
                    'Aktifkan Kamera',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleQrDetected(BarcodeCapture capture) async {
    if (_isProcessing || !_shouldRunScanner) return;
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
    await _stopScanner();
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
        _syncScannerLifecycle();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: _scannerController,
      builder: (context, scannerState, _) {
        final torchAvailable =
            scannerState.isInitialized &&
            scannerState.isRunning &&
            scannerState.torchState != TorchState.unavailable;
        final torchOn = scannerState.torchState == TorchState.on;
        final isCameraLive =
            scannerState.isInitialized &&
            scannerState.isRunning &&
            scannerState.error == null &&
            _startExceptionText == null;
        final isCameraStarting =
            _isStartingCamera || scannerState.isStarting;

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
                      children: [
                        const Expanded(
                          child: Text(
                            'Pemindai Kamera QR',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _isStartingCamera
                              ? null
                              : _switchCameraFacing,
                          icon: const Icon(
                            Icons.cameraswitch_outlined,
                            color: AppColors.accentCyan,
                          ),
                          tooltip: _cameraFacing == CameraFacing.back
                              ? 'Ganti ke Kamera Depan'
                              : 'Ganti ke Kamera Belakang',
                        ),
                        IconButton(
                          onPressed: torchAvailable
                              ? () async {
                                  try {
                                    await _scannerController.toggleTorch();
                                  } catch (_) {
                                    // Abaikan jika perangkat tidak mendukung flash.
                                  }
                                }
                              : null,
                          icon: Icon(
                            torchOn
                                ? Icons.flashlight_on_rounded
                                : Icons.flashlight_off_rounded,
                            color: !torchAvailable
                                ? AppColors.textSecondary.withValues(alpha: 0.4)
                                : (torchOn
                                      ? AppColors.primaryButton
                                      : AppColors.accentCyan),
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
                            // Latar gelap dasar agar latar kartu tidak tembus jika texture kosong
                            const ColoredBox(color: Colors.black),

                            // Widget kamera utama (tidak tertutup widget buram)
                            MobileScanner(
                              controller: _scannerController,
                              useAppLifecycleState: false,
                              onDetect: _handleQrDetected,
                              placeholderBuilder: (context) =>
                                  _buildPlaceholderPanel(
                                    isStarting: isCameraStarting,
                                  ),
                              errorBuilder: (context, error) =>
                                  _buildErrorPanel(
                                    _describeScannerError(error),
                                  ),
                            ),

                            // Jika controller sudah pernah init lalu stop() dipanggil (textureId null,
                            // error null), MobileScanner merender SizedBox kosong. Tampilkan panel status
                            // agar tidak menyisakan bingkai kosong di atas latar kartu.
                            if (_startExceptionText != null)
                              _buildErrorPanel(_startExceptionText!)
                            else if (scannerState.isInitialized &&
                                !scannerState.isRunning &&
                                scannerState.error == null)
                              _buildPlaceholderPanel(
                                isStarting: isCameraStarting,
                              ),

                            // Bingkai & garis pindai hanya tampil di atas kamera yang sedang aktif
                            if (isCameraLive)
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
                                                  margin:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.accentCyan,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: AppColors
                                                            .accentCyan
                                                            .withValues(
                                                              alpha: 0.7,
                                                            ),
                                                        blurRadius: 8,
                                                      ),
                                                    ],
                                                  ),
                                                )
                                                .animate(
                                                  controller:
                                                      _scanLineController,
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
                                color: AppColors.background.withValues(
                                  alpha: 0.72,
                                ),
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
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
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
                          onPressed:
                              _isProcessing ? null : _handleManualCheckIn,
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
      },
    );
  }
}
