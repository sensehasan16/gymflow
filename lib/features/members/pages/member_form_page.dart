import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/whatsapp_helper.dart';
import '../../../shared/widgets/circle_icon_button.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../providers/members_provider.dart';

/// Form tambah / ubah data member sesuai desain `form_member/screen.png`.
class MemberFormPage extends ConsumerStatefulWidget {
  const MemberFormPage({super.key, this.memberId});

  final String? memberId;

  @override
  ConsumerState<MemberFormPage> createState() => _MemberFormPageState();
}

class _MemberFormPageState extends ConsumerState<MemberFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _addressController = TextEditingController();

  String _gender = 'Laki-laki';
  bool _isSubmitting = false;
  bool _initialized = false;

  bool get _isEdit => widget.memberId != null;

  @override
  void dispose() {
    _nameController.dispose();
    _whatsappController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final repo = ref.read(membersRepositoryProvider);
    if (repo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Konfigurasi Supabase belum diisi.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      if (_isEdit) {
        await repo.updateMember(
          id: widget.memberId!,
          name: _nameController.text,
          whatsapp: _whatsappController.text,
          gender: _gender,
          address: _addressController.text,
        );
        ref.invalidate(memberDetailProvider(widget.memberId!));
      } else {
        await repo.createMember(
          name: _nameController.text,
          whatsapp: _whatsappController.text,
          gender: _gender,
          address: _addressController.text,
        );
      }
      ref.invalidate(membersListProvider);
      ref.invalidate(dashboardSummaryProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Data member berhasil diperbarui.'
                : 'Member baru berhasil ditambahkan.',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan data member: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEdit && !_initialized) {
      final detailAsync = ref.watch(memberDetailProvider(widget.memberId!));
      detailAsync.whenData((detail) {
        if (!_initialized) {
          _initialized = true;
          _nameController.text = detail.member.name;
          _whatsappController.text = detail.member.whatsapp;
          _addressController.text = detail.member.address ?? '';
          _gender = detail.member.gender;
        }
      });

      if (detailAsync.isLoading) {
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: AppColors.accentCyan),
          ),
        );
      }
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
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
                          Text(
                            _isEdit
                                ? 'Ubah Data Member'
                                : 'Tambah Member Baru',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            'Lengkapi data keanggotaan gym',
                            style: TextStyle(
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
                          'Data Member',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Nama Lengkap',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Budi Santoso',
                          ),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Nama lengkap wajib diisi.'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Nomor WhatsApp',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _whatsappController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            hintText: '+62 812-3456-7890 atau 0812...',
                          ),
                          validator: (v) {
                            final text = (v ?? '').trim();
                            if (text.isEmpty) {
                              return 'Nomor WhatsApp wajib diisi.';
                            }
                            if (WhatsAppHelper.normalizePhone(text) == null) {
                              return 'Format nomor WhatsApp tidak valid.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Jenis Kelamin',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _gender,
                          dropdownColor: AppColors.card,
                          items: const [
                            DropdownMenuItem(
                              value: 'Laki-laki',
                              child: Text('Laki-laki'),
                            ),
                            DropdownMenuItem(
                              value: 'Perempuan',
                              child: Text('Perempuan'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _gender = value);
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Alamat (opsional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _addressController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText:
                                'Contoh: Jl. Melati No. 12, Jakarta Selatan',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.textOnPrimary,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    _isSubmitting
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan Perubahan' : 'Simpan Member'),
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
