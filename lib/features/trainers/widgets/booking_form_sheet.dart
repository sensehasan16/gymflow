import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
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
  DateTime _date = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  final _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (_memberId == null || _trainerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih member dan trainer terlebih dahulu.'),
        ),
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
      await repo.createBooking(
        memberId: _memberId!,
        trainerId: _trainerId!,
        bookingDate: _date,
        startTime: '${_formatTimeOfDay(_startTime)}:00',
        endTime: '${_formatTimeOfDay(_endTime)}:00',
        notes: _notesController.text,
      );

      ref.invalidate(trainerBookingsProvider);
      ref.invalidate(trainersListProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking trainer berhasil dicatat.')),
      );
    } catch (e) {
      if (!mounted) return;
      final text = e.toString().toLowerCase().contains('tumpang tindih')
          ? 'Jadwal trainer bentrok dengan booking lain yang masih menunggu atau terjadwal.'
          : 'Gagal menyimpan booking: $e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
                        child: Text('${t.name} · ${t.specialization}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _trainerId = v),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 7),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _date = picked);
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text('Tanggal: ${DateFormatter.fullDate(_date)}'),
              ),
              const SizedBox(height: 12),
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
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(shape: const StadiumBorder()),
                onPressed: _isSubmitting ? null : _submit,
                child: Text(_isSubmitting ? 'Menyimpan...' : 'Simpan Booking'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
