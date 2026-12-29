import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../members/data/member_models.dart';
import '../../members/providers/members_provider.dart';
import '../data/trainer_models.dart';
import '../providers/trainers_provider.dart';

Future<void> showBookingFormSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _BookingFormSheet(),
  );
}

class _BookingFormSheet extends ConsumerStatefulWidget {
  const _BookingFormSheet();

  @override
  ConsumerState<_BookingFormSheet> createState() => _BookingFormSheetState();
}

class _BookingFormSheetState extends ConsumerState<_BookingFormSheet> {
  String? _memberId;
  String? _trainerId;
  String _paymentMethod = 'cash';
  final List<DateTime> _selectedDates = [];
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    _selectedDates.add(DateTime(nowWib.year, nowWib.month, nowWib.day));
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  DateTime get _todayWib {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    return DateTime(nowWib.year, nowWib.month, nowWib.day);
  }

  Future<void> _addDate() async {
    final today = _todayWib;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDates.isNotEmpty ? _selectedDates.last : today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null) return;

    final normalized = DateTime(picked.year, picked.month, picked.day);
    if (_selectedDates.any((d) => d == normalized)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal tersebut sudah dipilih.')),
      );
      return;
    }

    setState(() {
      _selectedDates.add(normalized);
      _selectedDates.sort();
    });
  }

  Future<void> _submit() async {
    if (_memberId == null || _trainerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih member dan trainer terlebih dahulu.'),
        ),
      );
      return;
    }

    if (_selectedDates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu tanggal booking.')),
      );
      return;
    }

    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jam selesai harus lebih besar dari jam mulai.'),
        ),
      );
      return;
    }

    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;

    setState(() => _isSubmitting = true);
    try {
      final result = await repo.createBookingMultiDate(
        memberId: _memberId!,
        trainerId: _trainerId!,
        dates: _selectedDates,
        startTime: '${_formatTimeOfDay(_startTime)}:00',
        endTime: '${_formatTimeOfDay(_endTime)}:00',
        paymentMethod: _paymentMethod,
        notes: _notesController.text,
      );

      ref.invalidate(trainerBookingsProvider);
      ref.invalidate(trainersListProvider);
      if (!mounted) return;

      final router = GoRouter.maybeOf(context);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();

      if (result.midtransWarning != null) {
        messenger.showSnackBar(SnackBar(content: Text(result.midtransWarning!)));
      } else {
        messenger.showSnackBar(
          const SnackBar(content: Text('Booking trainer berhasil dicatat.')),
        );
      }

      if (_paymentMethod == 'midtrans' &&
          result.bookingId != null &&
          router != null) {
        router.push('/booking/${result.bookingId}');
      }
    } catch (e) {
      if (!mounted) return;
      final raw = e.toString();
      final lower = raw.toLowerCase();
      String message = 'Gagal menyimpan booking: $raw';
      if (lower.contains('bentrok')) {
        final match = RegExp(
          r'Jadwal trainer bentrok pada tanggal:[^,\n]*([0-9A-Za-z ,-]+)?',
        ).firstMatch(raw);
        message = match != null
            ? match.group(0)!
            : 'Jadwal trainer bentrok pada salah satu tanggal yang dipilih.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members = (ref.watch(membersListProvider).asData?.value ??
            const <MemberListItem>[])
        .where((m) => m.isActive)
        .toList();
    final trainers = (ref.watch(trainersListProvider).asData?.value ??
            const <TrainerModel>[])
        .where((t) => t.isActive)
        .toList();

    final selectedTrainer = trainers
        .where((t) => t.id == _trainerId)
        .firstOrNull;
    final previewTotal = selectedTrainer != null
        ? selectedTrainer.sessionPrice * _selectedDates.length
        : 0;

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Catat Booking Trainer',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue:
                    members.any((m) => m.id == _memberId) ? _memberId : null,
                dropdownColor: AppColors.card,
                decoration: const InputDecoration(labelText: 'Pilih Member'),
                items: members
                    .map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.name} (${m.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _memberId = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue:
                    trainers.any((t) => t.id == _trainerId) ? _trainerId : null,
                dropdownColor: AppColors.card,
                decoration: const InputDecoration(labelText: 'Pilih Trainer'),
                items: trainers
                    .map(
                      (t) => DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${t.name} · ${CurrencyFormatter.format(t.sessionPrice)}/sesi',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _trainerId = v),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tanggal Sesi (${_selectedDates.length} hari)',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addDate,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Tambah Tanggal',
                      style: TextStyle(color: AppColors.accentCyan),
                    ),
                  ),
                ],
              ),
              if (_selectedDates.isEmpty)
                const Text(
                  'Belum ada tanggal dipilih.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _selectedDates.map((d) {
                    return InputChip(
                      label: Text(
                        DateFormatter.shortDate(d),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: AppColors.background,
                      deleteIconColor: AppColors.danger,
                      onDeleted: _selectedDates.length > 1
                          ? () => setState(() => _selectedDates.remove(d))
                          : null,
                    );
                  }).toList(),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _startTime,
                        );
                        if (picked != null) {
                          setState(() => _startTime = picked);
                        }
                      },
                      child: Text('Mulai: ${_formatTimeOfDay(_startTime)}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _endTime,
                        );
                        if (picked != null) {
                          setState(() => _endTime = picked);
                        }
                      },
                      child: Text('Selesai: ${_formatTimeOfDay(_endTime)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Fokus latihan upper body',
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Metode Pembayaran',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _BookingMethodChip(
                      label: 'Tunai',
                      icon: Icons.payments_outlined,
                      selected: _paymentMethod == 'cash',
                      onTap: () => setState(() => _paymentMethod = 'cash'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BookingMethodChip(
                      label: 'Midtrans Sandbox',
                      icon: Icons.qr_code_2_rounded,
                      selected: _paymentMethod == 'midtrans',
                      onTap: () => setState(() => _paymentMethod = 'midtrans'),
                    ),
                  ),
                ],
              ),
              if (selectedTrainer != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _paymentMethod == 'midtrans'
                            ? 'Ringkasan Biaya (Midtrans Sandbox)'
                            : 'Ringkasan Biaya (Tunai)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_selectedDates.length} hari × ${CurrencyFormatter.format(selectedTrainer.sessionPrice)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          Text(
                            CurrencyFormatter.format(previewTotal),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.accentCyan,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                onPressed: _isSubmitting ? null : _submit,
                child: Text(
                  _isSubmitting
                      ? 'Menyimpan...'
                      : (_paymentMethod == 'midtrans'
                            ? 'Simpan & Bayar Midtrans'
                            : 'Simpan Booking'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingMethodChip extends StatelessWidget {
  const _BookingMethodChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryButton.withValues(alpha: 0.16)
              : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryButton : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primaryButton : AppColors.accentCyan,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppColors.primaryButton
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
