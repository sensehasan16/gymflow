import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_model.dart';

/// Repository autentikasi admin menggunakan Supabase Auth dan tabel `admins`.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  Future<AdminProfile> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw const AuthException('Gagal masuk. Periksa kembali akun Anda.');
    }

    final adminRow = await _client
        .from('admins')
        .select('id, auth_user_id, name')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (adminRow == null) {
      await _client.auth.signOut();
      throw const AuthException(
        'Akun ini tidak terdaftar sebagai admin GymFlow.',
      );
    }

    return AdminProfile.fromMap(adminRow, email: user.email ?? email.trim());
  }

  Future<AdminProfile?> fetchCurrentAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final adminRow = await _client
        .from('admins')
        .select('id, auth_user_id, name')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (adminRow == null) return null;

    return AdminProfile.fromMap(adminRow, email: user.email ?? '-');
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
