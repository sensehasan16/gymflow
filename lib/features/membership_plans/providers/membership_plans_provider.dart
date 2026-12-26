import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/membership_plan_model.dart';
import '../data/membership_plans_repository.dart';

final membershipPlansRepositoryProvider =
    Provider<MembershipPlansRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return MembershipPlansRepository(client);
});

final membershipPlansProvider = FutureProvider<List<MembershipPlan>>((ref) async {
  final repo = ref.watch(membershipPlansRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchPlans();
});

final activeMembershipPlansProvider =
    FutureProvider<List<MembershipPlan>>((ref) async {
  final repo = ref.watch(membershipPlansRepositoryProvider);
  if (repo == null) return const [];
  return repo.fetchPlans(onlyActive: true);
});
