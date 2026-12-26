import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/whatsapp_helper.dart';
import '../data/notifications_repository.dart';
import '../providers/notifications_provider.dart';

/// Modal Pratinjau WhatsApp sesuai desain `pratinjau_whatsapp/screen.png` & PRD 5.11.
Future<void> showWhatsAppPreviewSheet(
  BuildContext context,
  WidgetRef ref, {
  required String memberId,
  required String memberName,
  required String memberCode,
  required String whatsapp,
  String? planName,
  DateTime? endDate,
  bool allowMemberCardTemplate = true,
  WhatsAppTemplateType initialTemplate = WhatsAppTemplateType.registration,
  String? customMessage,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _WhatsAppPreviewSheet(
      memberId: memberId,
      memberName: memberName,
      memberCode: memberCode,
      whatsapp: whatsapp,
      planName: planName,
      endDate: endDate,
      allowMemberCardTemplate: allowMemberCardTemplate,
      initialTemplate: initialTemplate,
      customMessage: customMessage,
    ),
  );
}

class _WhatsAppPreviewSheet extends ConsumerStatefulWidget {
  const _WhatsAppPreviewSheet({
    required this.memberId,
    required this.memberName,
    required this.memberCode,
    required this.whatsapp,
    this.planName,
    this.endDate,
    required this.allowMemberCardTemplate,
    required this.initialTemplate,
    this.customMessage,
  });

  final String memberId;
  final String memberName;
  final String memberCode;
  final String whatsapp;
  final String? planName;
  final DateTime? endDate;
  final bool allowMemberCardTemplate;
  final WhatsAppTemplateType initialTemplate;
  final String? customMessage;

  @override
  ConsumerState<_WhatsAppPreviewSheet> createState() =>
      _WhatsAppPreviewSheetState();
}

class _WhatsAppPreviewSheetState extends ConsumerState<_WhatsAppPreviewSheet> {
  late WhatsAppTemplateType _selectedTemplate;
  late final TextEditingController _messageController;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _selectedTemplate =
        (!widget.allowMemberCardTemplate &&
            widget.initialTemplate == WhatsAppTemplateType.memberCard)
        ? WhatsAppTemplateType.registration
        : widget.initialTemplate;
    _messageController = TextEditingController(
      text: widget.customMessage ?? _buildTemplateText(_selectedTemplate),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  String _buildTemplateText(WhatsAppTemplateType type) {
    final plan = widget.planName ?? 'Membership';
    final endText = widget.endDate != null
        ? DateFormatter.fullDate(widget.endDate!)
        : '-';

    switch (type) {
      case WhatsAppTemplateType.registration:
        return 'Halo ${widget.memberName}, selamat bergabung di GymFlow! '
            'ID Member Anda adalah ${widget.memberCode}. Simpan ID ini untuk keperluan check-in di resepsionis.';
      case WhatsAppTemplateType.memberCard:
        return 'Halo ${widget.memberName}, berikut Kartu Member Digital GymFlow Anda '
            '(ID: ${widget.memberCode}). Paket $plan aktif sampai $endText. '
            'Tunjukkan QR Code pada kartu saat check-in di resepsionis.';
      case WhatsAppTemplateType.paymentConfirmation:
        return 'Halo ${widget.memberName}, pembayaran paket $plan Anda telah kami terima dan berstatus Lunas. '
            'Masa aktif berlaku sampai $endText. Terima kasih!';
      case WhatsAppTemplateType.expiryReminder:
        return 'Halo ${widget.memberName} (${widget.memberCode}), masa aktif paket $plan Anda akan berakhir pada $endText. '
            'Segera lakukan perpanjangan agar tetap dapat menikmati fasilitas gym.';
      case WhatsAppTemplateType.renewal:
        return 'Halo ${widget.memberName}, perpanjangan paket $plan Anda (ID: ${widget.memberCode}) telah aktif sampai $endText. '
            'Selamat berlatih kembali di GymFlow!';
      case WhatsAppTemplateType.trainerBooking:
        return 'Halo ${widget.memberName}, jadwal sesi latihan Anda bersama trainer di GymFlow sudah tercatat. '
            'Mohon hadir 10 menit sebelum sesi dimulai.';
    }
  }

  Future<void> _openWhatsApp() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi pesan tidak boleh kosong.')),
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      final repo = ref.read(notificationsRepositoryProvider);
      if (repo != null) {
        await repo.logPreparedMessage(
          memberId: widget.memberId,
          type: _selectedTemplate.dbType,
          message: text,
        );
      }

      final uri = WhatsAppHelper.buildClickToChatUri(
        phone: widget.whatsapp,
        message: text,
      );
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp.')),
        );
        return;
      }
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyiapkan pesan WhatsApp: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final availableTemplates = WhatsAppTemplateType.values
        .where(
          (t) =>
              widget.allowMemberCardTemplate ||
              t != WhatsAppTemplateType.memberCard,
        )
        .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pratinjau WhatsApp',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: availableTemplates.map((t) {
                    final selected = _selectedTemplate == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t.label),
                        selected: selected,
                        selectedColor: AppColors.primaryButton,
                        backgroundColor: AppColors.background,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.textOnPrimary
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedTemplate = t;
                            _messageController.text = _buildTemplateText(t);
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nomor WhatsApp Member',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 18,
                      color: AppColors.accentCyan,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '+${widget.whatsapp}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Pesan',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _messageController,
                maxLines: 5,
              ),
              if (_selectedTemplate == WhatsAppTemplateType.memberCard) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.accentWarm,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Simpan atau bagikan gambar kartu terlebih dahulu, lalu lampirkan di WhatsApp sebelum mengirim.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                onPressed: _isSending ? null : _openWhatsApp,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(_isSending ? 'Membuka...' : 'Buka WhatsApp'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
