import 'package:supabase_flutter/supabase_flutter.dart';

import 'membership_plan_model.dart';

/// Repository CRUD paket membership pada tabel `membership_plans`.
class MembershipPlansRepository {
  MembershipPlansRepository(this._client);

  final SupabaseClient _client;

  Future<List<MembershipPlan>> fetchPlans({bool onlyActive = false}) async {
    var query = _client.from('membership_plans').select();
    if (onlyActive) {
      query = query.eq('is_active', true);
    }
    final rows = await query.order('duration_days', ascending: true);
    return List<Map<String, dynamic>>.from(rows as List)
        .map(MembershipPlan.fromMap)
        .toList();
  }

  Future<void> createPlan({
    required String name,
    required int durationDays,
    required int price,
    String? description,
  }) async {
    await _client.from('membership_plans').insert({
      'name': name.trim(),
      'duration_days': durationDays,
      'price': price,
      'description': (description ?? '').trim().isEmpty
          ? null
          : description!.trim(),
    });
  }

  Future<void> updatePlan({
    required String id,
    required String name,
    required int durationDays,
    required int price,
    String? description,
  }) async {
    await _client
        .from('membership_plans')
        .update({
          'name': name.trim(),
          'duration_days': durationDays,
          'price': price,
          'description': (description ?? '').trim().isEmpty
              ? null
              : description!.trim(),
        })
        .eq('id', id);
  }

  Future<void> setPlanActive(String id, bool isActive) async {
    await _client
        .from('membership_plans')
        .update({'is_active': isActive})
        .eq('id', id);
  }
}
