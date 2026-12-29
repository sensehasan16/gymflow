import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/initial_avatar.dart';
import '../../../shared/widgets/scale_tap.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/widgets/whatsapp_preview_sheet.dart';
import '../data/trainer_models.dart';
import '../providers/trainers_provider.dart';
import 'booking_form_sheet.dart';

/// Tampilan tab Booking Trainer sesuai desain `booking_trainer/screen.png` & PRD 5.10.
class BookingsTabView extends ConsumerWidget {
  const BookingsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(trainerBookingsProvider);
    final selectedDate = ref.watch(bookingDateFilterProvider);

    final today = DateTime.now();
    final days = List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day).add(
        Duration(days: i - 1),
      ),
    );

    return bookingsAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.accentCyan),
      ),
      error: (_, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Gagal memuat jadwal booking.'),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => ref.invalidate(trainerBookingsProvider),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (bookings) {
        final filtered = selectedDate == null
            ? bookings
            : bookings.where((b) {
                return b.dates.any(
                  (d) =>
                      d.year == selectedDate.year &&
                      d.month == selectedDate.month &&
                      d.day == selectedDate.day,
                );
              }).toList();

        return RefreshIndicator(
          color: AppColors.accentCyan,
          backgroundColor: AppColors.card,
          onRefresh: () async => ref.invalidate(trainerBookingsProvider),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 118),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('MMMM yyyy', 'id_ID')
                        .format(selectedDate ?? today),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () => showBookingFormSheet(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Booking'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Strip tanggal + opsi Semua
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => ref
                            .read(bookingDateFilterProvider.notifier)
                            .setDate(null),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: selectedDate == null
                                ? AppColors.primaryButton
                                : AppColors.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selectedDate == null
                                  ? AppColors.primaryButton
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            'Semua',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: selectedDate == null
                                  ? AppColors.textOnPrimary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    ...days.map((d) {
                      final isSelected =
                          selectedDate != null &&
                          d.year == selectedDate.year &&
                          d.month == selectedDate.month &&
                          d.day == selectedDate.day;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () => ref
                              .read(bookingDateFilterProvider.notifier)
                              .setDate(d),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 56,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primaryButton
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primaryButton
                                    : AppColors.border,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('EEE', 'id_ID').format(d),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected
                                        ? AppColors.textOnPrimary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${d.day}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? AppColors.textOnPrimary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Belum ada jadwal booking pada tanggal ini.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BookingCard(booking: b),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking});

  final TrainerBookingModel booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final datesLabel = booking.dates.length <= 1
        ? (booking.dates.isNotEmpty
              ? DateFormatter.shortDate(booking.dates.first)
              : '-')
        : '${booking.dates.length} hari (${DateFormatter.shortDate(booking.dates.first)}, ...)';

    return ScaleTap(
      onTap: () => context.push('/booking/${booking.id}'),
      child: Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => context.push('/booking/${booking.id}'),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  InitialAvatar(name: booking.trainerName, radius: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${booking.trainerName} · ${booking.memberName}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$datesLabel · ${booking.timeRange}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.accentCyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          booking.hasRecordedPrice
                              ? '${booking.paymentMethodLabel} · ${CurrencyFormatter.format(booking.totalAmount!)}'
                              : 'Harga belum dicatat',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: booking.hasRecordedPrice
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusBadge(
                        label: booking.statusLabel,
                        color: booking.statusColor,
                        foregroundColor: booking.statusForegroundColor,
                      ),
                      const SizedBox(height: 6),
                      StatusBadge(
                        label: booking.paymentStatusLabel,
                        color: booking.paymentStatusColor,
                      ),
                    ],
                  ),
                ],
              ),
              if (booking.notes != null && booking.notes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  booking.notes!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (booking.status == 'pending') ...[
                    _StatusActionChip(
                      label: 'Setujui',
                      color: AppColors.success,
                      onTap: () => _updateStatus(context, ref, 'approved'),
                    ),
                    if (booking.canCancelOrReject)
                      _StatusActionChip(
                        label: 'Tolak',
                        color: AppColors.danger,
                        onTap: () => _updateStatus(context, ref, 'rejected'),
                      ),
                  ],
                  if (booking.status == 'approved') ...[
                    _StatusActionChip(
                      label: 'Selesai',
                      color: AppColors.accentCyan,
                      onTap: () => _updateStatus(context, ref, 'completed'),
                    ),
                    if (booking.canCancelOrReject)
                      _StatusActionChip(
                        label: 'Batalkan',
                        color: AppColors.secondarySurface,
                        onTap: () => _updateStatus(context, ref, 'cancelled'),
                      ),
                  ],
                  if (booking.memberWhatsapp.isNotEmpty)
                    _StatusActionChip(
                      label: 'WhatsApp',
                      color: AppColors.primaryButton,
                      onTap: () {
                        final datesText = booking.dates
                            .map(DateFormatter.shortDate)
                            .join(', ');
                        final totalText = booking.hasRecordedPrice
                            ? CurrencyFormatter.format(booking.totalAmount!)
                            : '-';
                        showWhatsAppPreviewSheet(
                          context,
                          ref,
                          memberId: booking.memberId,
                          memberName: booking.memberName,
                          memberCode: booking.memberCode,
                          whatsapp: booking.memberWhatsapp,
                          allowMemberCardTemplate: false,
                          initialTemplate: WhatsAppTemplateType.trainerBooking,
                          customMessage:
                              'Halo ${booking.memberName}, jadwal sesi latihan Anda bersama ${booking.trainerName} '
                              'pada tanggal $datesText pukul ${booking.timeRange} '
                              'berstatus ${booking.statusLabel} (Total: $totalText · ${booking.paymentStatusLabel}).',
                        );
                      },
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

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    String status,
  ) async {
    final repo = ref.read(trainersRepositoryProvider);
    if (repo == null) return;
    try {
      await repo.updateBookingStatus(booking.id, status);
      ref.invalidate(trainerBookingsProvider);
      ref.invalidate(trainersListProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memperbarui status booking: $e')),
      );
    }
  }
}

class _StatusActionChip extends StatelessWidget {
  const _StatusActionChip({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color == AppColors.secondarySurface
                ? AppColors.textPrimary
                : color,
          ),
        ),
      ),
    );
  }
}
