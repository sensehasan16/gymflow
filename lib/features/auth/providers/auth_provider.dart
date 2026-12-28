import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../shared/providers/supabase_provider.dart';
import '../data/admin_model.dart';
import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return AuthRepository(client);
});

/// Menyediakan profil admin yang sedang login.
final currentAdminProvider = FutureProvider<AdminProfile?>((ref) async {
  ref.watch(authStateChangesProvider);
  final repo = ref.watch(authRepositoryProvider);
  if (repo == null) return null;
  return repo.fetchCurrentAdmin();
});

/// Controller untuk proses login, registrasi, & logout admin.
class AuthController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) {
      throw const AuthException(
        'Konfigurasi Supabase belum diisi di env.json.',
      );
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repo.signIn(email: email, password: password);
    });
    if (state.hasError) {
      throw state.error!;
    }
    ref.invalidate(currentAdminProvider);
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) {
      throw const AuthException(
        'Konfigurasi Supabase belum diisi di env.json.',
      );
    }
    state = const AsyncLoading();
    bool sessionActive = false;
    state = await AsyncValue.guard(() async {
      sessionActive = await repo.signUp(
        name: name,
        email: email,
        password: password,
      );
    });
    if (state.hasError) {
      throw state.error!;
    }
    ref.invalidate(currentAdminProvider);
    return sessionActive;
  }

  Future<void> signOut() async {
    final repo = ref.read(authRepositoryProvider);
    if (repo == null) return;
    state = const AsyncLoading();
    state = await AsyncValue.guard(repo.signOut);
    ref.invalidate(currentAdminProvider);
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
