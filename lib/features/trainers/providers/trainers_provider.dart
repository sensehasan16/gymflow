import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/trainer_models.dart';
import '../data/trainers_repository.dart';

class BookingDateFilterNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void setDate(DateTime? date) => state = date;
}

final bookingDateFilterProvider =
    NotifierProvider<BookingDateFilterNotifier, DateTime?>(
  BookingDateFilterNotifier.new,
);

final trainersRepositoryProvider = Provider<TrainersRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return TrainersRepository(client);
});

final trainersListProvider = FutureProvider<List<TrainerModel>>((ref) async {
  final repo = ref.watch(trainersRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchTrainers();
});

final trainerBookingsProvider = FutureProvider<List<TrainerBookingModel>>((
  ref,
) async {
  final repo = ref.watch(trainersRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchBookings();
});

final bookingDetailProvider =
    FutureProvider.family<TrainerBookingModel, String>((ref, bookingId) async {
      final repo = ref.watch(trainersRepositoryProvider);
      if (repo == null) {
        throw StateError('Konfigurasi Supabase belum diisi.');
      }
      return repo.fetchBookingDetail(bookingId);
    });
