import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../data/membership_plan_model.dart';
import '../providers/membership_plans_provider.dart';

/// Modal bottom sheet untuk menambah atau mengubah paket membership.
Future<void> showPlanFormSheet(
  BuildContext context,
  WidgetRef ref, {
  MembershipPlan? plan,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _PlanFormSheet(plan: plan),
  );
}

class _PlanFormSheet extends ConsumerStatefulWidget {
  const _PlanFormSheet({this.plan});

  final MembershipPlan? plan;

  @override
  ConsumerState<_PlanFormSheet> createState() => _PlanFormSheetState();
}

class _PlanFormSheetState extends ConsumerState<_PlanFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _durationController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  bool _isSubmitting = false;

  bool get _isEdit => widget.plan != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.plan?.name ?? '');
    _durationController = TextEditingController(
      text: widget.plan != null ? '${widget.plan!.durationDays}' : '',
    );
    _priceController = TextEditingController(
      text: widget.plan != null ? '${widget.plan!.price}' : '',
    );
    _descriptionController = TextEditingController(
      text: widget.plan?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final repo = ref.read(membershipPlansRepositoryProvider);
    if (repo == null) return;

    setState(() => _isSubmitting = true);
    try {
      final duration = int.parse(_durationController.text.trim());
      final price = int.parse(_priceController.text.trim());

      if (_isEdit) {
        await repo.updatePlan(
          id: widget.plan!.id,
          name: _nameController.text,
          durationDays: duration,
          price: price,
          description: _descriptionController.text,
        );
      } else {
        await repo.createPlan(
          name: _nameController.text,
          durationDays: duration,
          price: price,
          description: _descriptionController.text,
        );
      }

      ref.invalidate(membershipPlansProvider);
      ref.invalidate(activeMembershipPlansProvider);

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Paket berhasil diperbarui.'
                : 'Paket baru berhasil ditambahkan.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan paket: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
                  _isEdit ? 'Edit Paket Membership' : 'Tambah Paket Membership',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Paket',
                    hintText: 'Contoh: Bulanan',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Nama paket wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Durasi (Hari)',
                          hintText: '30',
                        ),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Durasi > 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Harga (Rp)',
                          hintText: '250000',
                        ),
                        validator: (v) {
                          final parsed = int.tryParse((v ?? '').trim());
                          if (parsed == null || parsed < 0) {
                            return 'Harga valid';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    hintText: 'Akses penuh alat gym',
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: Text(
                    _isSubmitting
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan Perubahan' : 'Tambah Paket'),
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
