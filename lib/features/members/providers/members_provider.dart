import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/member_models.dart';
import '../data/members_repository.dart';

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
}

class MemberFilterNotifier extends Notifier<String> {
  @override
  String build() => 'Semua';

  void setFilter(String value) => state = value;
}

final memberSearchQueryProvider = NotifierProvider<SearchQueryNotifier, String>(
  SearchQueryNotifier.new,
);

final memberStatusFilterProvider =
    NotifierProvider<MemberFilterNotifier, String>(MemberFilterNotifier.new);

final membersRepositoryProvider = Provider<MembersRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return MembersRepository(client);
});

final membersListProvider = FutureProvider<List<MemberListItem>>((ref) async {
  final repo = ref.watch(membersRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchMembers();
});

final filteredMembersProvider = Provider<AsyncValue<List<MemberListItem>>>((
  ref,
) {
  final membersAsync = ref.watch(membersListProvider);
  final query = ref.watch(memberSearchQueryProvider).trim().toLowerCase();
  final filter = ref.watch(memberStatusFilterProvider);

  return membersAsync.whenData((items) {
    return items.where((m) {
      final matchesFilter = switch (filter) {
        'Aktif' =>
          m.statusCategory == MemberStatusCategory.active ||
              m.statusCategory == MemberStatusCategory.expiringSoon,
        'Segera Habis' => m.statusCategory == MemberStatusCategory.expiringSoon,
        'Kedaluwarsa' => m.statusCategory == MemberStatusCategory.expired,
        'Nonaktif' => m.statusCategory == MemberStatusCategory.inactive,
        _ => true,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      return m.name.toLowerCase().contains(query) ||
          m.code.toLowerCase().contains(query) ||
          m.whatsapp.toLowerCase().contains(query);
    }).toList();
  });
});

final memberDetailProvider = FutureProvider.family<MemberDetail, String>((
  ref,
  memberId,
) async {
  final repo = ref.watch(membersRepositoryProvider);
  if (repo == null) {
    throw StateError('Konfigurasi Supabase belum diisi.');
  }
  return repo.fetchMemberDetail(memberId);
});
