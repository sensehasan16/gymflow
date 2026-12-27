import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/whatsapp_helper.dart';
import '../data/trainer_models.dart';
import '../providers/trainers_provider.dart';

Future<void> showTrainerFormSheet(
  BuildContext context,
  WidgetRef ref, {
  TrainerModel? trainer,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _TrainerFormSheet(trainer: trainer),
  );
}

class _TrainerFormSheet extends ConsumerStatefulWidget {
  const _TrainerFormSheet({this.trainer});

  final TrainerModel? trainer;

  @override
  ConsumerState<_TrainerFormSheet> createState() => _TrainerFormSheetState();
}

class _TrainerFormSheetState extends ConsumerState<_TrainerFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  bool _isSubmitting = false;

  bool get _isEdit => widget.trainer != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.trainer?.name ?? '');
    _whatsappController = TextEditingController(
      text: widget.trainer?.whatsapp ?? '',
    );
    _priceController = TextEditingController(
      text: widget.trainer != null && widget.trainer!.sessionPrice > 0
          ? '${widget.trainer!.sessionPrice}'
          : '',
    );
    _descController = TextEditingController(
      text: widget.trainer?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isSubmitting = true);
    try {
      final sessionPrice = int.parse(_priceController.text.trim());
      if (_isEdit) {
        await repo.updateTrainer(
          id: widget.trainer!.id,
          name: _nameController.text,
          whatsapp: _whatsappController.text,
          sessionPrice: sessionPrice,
          description: _descController.text,
        );
      } else {
        await repo.createTrainer(
          name: _nameController.text,
          whatsapp: _whatsappController.text,
          sessionPrice: sessionPrice,
          description: _descController.text,
        );
      }
      ref.invalidate(trainersListProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Data trainer diperbarui.'
                : 'Trainer baru berhasil ditambahkan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan trainer: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEdit ? 'Edit Data Trainer' : 'Tambah Trainer',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Trainer',
                    hintText: 'Contoh: Coach Andi Wijaya',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Nama trainer wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _whatsappController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp',
                    hintText: '0812...',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) {
                      return 'Nomor WhatsApp wajib diisi.';
                    }
                    if (WhatsAppHelper.normalizePhone(v!) == null) {
                      return 'Format nomor WhatsApp tidak valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Harga per Sesi (Rp)',
                    hintText: 'Contoh: 150000',
                  ),
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Harga per sesi wajib lebih dari 0.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(
                    _isSubmitting
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan Perubahan' : 'Simpan Trainer'),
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
