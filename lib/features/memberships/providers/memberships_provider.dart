import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/membership_models.dart';
import '../data/memberships_repository.dart';

class MembershipFilterNotifier extends Notifier<String> {
  @override
  String build() => 'Perlu Tindakan';

  void setFilter(String value) => state = value;
}

final membershipFilterProvider =
    NotifierProvider<MembershipFilterNotifier, String>(
  MembershipFilterNotifier.new,
);

final membershipsRepositoryProvider = Provider<MembershipsRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return MembershipsRepository(client);
});

final membershipsListProvider = FutureProvider<List<MembershipRecord>>((
  ref,
) async {
  final repo = ref.watch(membershipsRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchMemberships();
});
