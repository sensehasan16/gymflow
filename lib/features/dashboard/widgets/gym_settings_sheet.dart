import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/config/gym_config.dart';
import '../../../core/constants/app_colors.dart';
import '../providers/gym_settings_provider.dart';

/// Membuka modal Pengaturan Tempat Gym (foto banner, nama gym, & alamat gym).
Future<void> showGymSettingsSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _GymSettingsSheet(),
  );
}

class _GymSettingsSheet extends ConsumerStatefulWidget {
  const _GymSettingsSheet();

  @override
  ConsumerState<_GymSettingsSheet> createState() => _GymSettingsSheetState();
}

class _GymSettingsSheetState extends ConsumerState<_GymSettingsSheet> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;

  Uint8List? _pickedBannerBytes;
  bool _resetBanner = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(gymSettingsProvider).asData?.value;
    _nameController = TextEditingController(
      text: current?.gymName ?? GymConfig.gymName,
    );
    _addressController = TextEditingController(
      text: current?.gymAddress ?? GymConfig.gymAddress,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedBannerBytes = bytes;
        _resetBanner = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memilih foto: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(gymSettingsProvider.notifier)
          .saveSettings(
            gymName: _nameController.text,
            gymAddress: _addressController.text,
            newBannerBytes: _pickedBannerBytes,
            resetToDefaultBanner: _resetBanner,
          );

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan profil gym berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan pengaturan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(gymSettingsProvider).asData?.value;
    final existingBytes = _resetBanner ? null : current?.bannerBytes;
    final previewBytes = _pickedBannerBytes ?? existingBytes;
    final hasCustomBanner = previewBytes != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pengaturan Tempat Gym',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Pratinjau Kotak Banner (ukuran tinggi 145 persis seperti di Dashboard)
                const Text(
                  'Pratinjau Banner Dashboard',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 145,
                    width: double.infinity,
                    child: previewBytes != null
                        ? Image.memory(previewBytes, fit: BoxFit.cover)
                        : Image.asset(
                            'assets/images/gym_banner_dashboard.png',
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
                const SizedBox(height: 10),

                // Keterangan Ukuran Foto agar pas di kotak
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.aspect_ratio_rounded,
                        size: 18,
                        color: AppColors.accentCyan,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ukuran foto agar pas di kotak: 1200 × 480 px (Rasio 5:2 Landscape)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.accentWarm,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              'Gunakan foto mendatar (landscape) format JPG/PNG dan posisikan objek utama di tengah agar tidak terpotong bagian atas atau bawahnya.',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _isSaving ? null : _pickImage,
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Pilih Foto Banner'),
                      ),
                    ),
                    if (hasCustomBanner) ...[
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => setState(() {
                                _pickedBannerBytes = null;
                                _resetBanner = true;
                              }),
                        child: const Text(
                          'Foto Bawaan',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),

                const Text(
                  'Nama Tempat Gym',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: PowerHouse Gym — Bandung',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Nama tempat gym wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),

                const Text(
                  'Alamat Tempat Gym',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _addressController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Jl. Merdeka No. 10, Bandung',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Alamat tempat gym wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 18),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: _isSaving ? null : _save,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    _isSaving ? 'Menyimpan...' : 'Simpan Pengaturan',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
