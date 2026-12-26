import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/check_in_models.dart';
import '../data/check_in_repository.dart';

class CheckInHistoryFilterNotifier extends Notifier<String> {
  @override
  String build() => 'Hari Ini';

  void setFilter(String value) => state = value;
}

final checkInHistoryFilterProvider =
    NotifierProvider<CheckInHistoryFilterNotifier, String>(
  CheckInHistoryFilterNotifier.new,
);

final checkInRepositoryProvider = Provider<CheckInRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return CheckInRepository(client);
});

final checkInHistoryProvider = FutureProvider<List<CheckInHistoryItem>>((
  ref,
) async {
  final repo = ref.watch(checkInRepositoryProvider);
  final filter = ref.watch(checkInHistoryFilterProvider);
  if (repo == null) return const [];
  return repo.fetchHistory(filter: filter);
});
