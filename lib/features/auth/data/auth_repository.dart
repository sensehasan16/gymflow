import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_model.dart';

/// Repository autentikasi admin menggunakan Supabase Auth dan tabel `admins`.
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  String _extractMetadataName(User user) {
    final meta = user.userMetadata;
    if (meta == null) return '';
    final raw = (meta['name'] ?? meta['full_name'] ?? '').toString().trim();
    return raw;
  }

  Future<Map<String, dynamic>?> _syncAdminRow({
    required String userId,
    required String name,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return null;

    try {
      final rpcRes = await _client.rpc(
        'sync_admin_profile',
        params: {'p_name': cleanName},
      );
      if (rpcRes is Map<String, dynamic>) {
        return rpcRes;
      }
      if (rpcRes is Map) {
        return Map<String, dynamic>.from(rpcRes);
      }
    } catch (_) {
      // Fallback langsung ke tabel admins jika RPC belum dijalankan.
    }

    try {
      final upserted = await _client
          .from('admins')
          .upsert(
            {'auth_user_id': userId, 'name': cleanName},
            onConflict: 'auth_user_id',
          )
          .select('id, auth_user_id, name')
          .maybeSingle();
      if (upserted != null) {
        return upserted;
      }
    } catch (_) {
      // Abaikan jika terhalang RLS sebelum migrasi SQL dijalankan.
    }

    try {
      return await _client
          .from('admins')
          .select('id, auth_user_id, name')
          .eq('auth_user_id', userId)
          .maybeSingle();
    } catch (_) {
      return null;
    }
  }

  /// Mendaftarkan akun admin baru (Nama, Email, Kata Sandi).
  /// Mengembalikan `true` jika sesi langsung aktif, atau `false` jika menunggu verifikasi email.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();

    final response = await _client.auth.signUp(
      email: cleanEmail,
      password: password,
      data: {'name': cleanName},
    );

    final user = response.user;
    if (user == null) {
      throw const AuthException('Gagal mendaftarkan akun admin.');
    }

    // Supabase mengembalikan identities kosong jika email sudah terdaftar saat Confirm Email aktif.
    if (user.identities != null && user.identities!.isEmpty) {
      throw const AuthException('Email ini sudah terdaftar. Silakan masuk.');
    }

    if (response.session != null) {
      await _syncAdminRow(userId: user.id, name: cleanName);
      return true;
    }

    return false;
  }

  Future<AdminProfile> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    final response = await _client.auth.signInWithPassword(
      email: cleanEmail,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw const AuthException('Gagal masuk. Periksa kembali akun Anda.');
    }

    final metaName = _extractMetadataName(user);

    Map<String, dynamic>? adminRow = await _client
        .from('admins')
        .select('id, auth_user_id, name')
        .eq('auth_user_id', user.id)
        .maybeSingle();

    if (adminRow == null && metaName.isNotEmpty) {
      adminRow = await _syncAdminRow(userId: user.id, name: metaName);
    }

    if (adminRow == null) {
      await _client.auth.signOut();
      throw const AuthException(
        'Akun ini tidak terdaftar sebagai admin GymFlow.',
      );
    }

    final currentDbName = ((adminRow['name'] as String?) ?? '').trim();
    if (currentDbName.isEmpty && metaName.isNotEmpty) {
      adminRow =
          await _syncAdminRow(userId: user.id, name: metaName) ??
          {...adminRow, 'name': metaName};
    }

    return AdminProfile.fromMap(adminRow, email: user.email ?? cleanEmail);
  }

  Future<AdminProfile?> fetchCurrentAdmin() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final metaName = _extractMetadataName(user);

    Map<String, dynamic>? adminRow;
    try {
      adminRow = await _client
          .from('admins')
          .select('id, auth_user_id, name')
          .eq('auth_user_id', user.id)
          .maybeSingle();
    } catch (_) {
      adminRow = null;
    }

    if (adminRow == null) {
      if (metaName.isEmpty) return null;
      adminRow = await _syncAdminRow(userId: user.id, name: metaName);
      if (adminRow == null) {
        return AdminProfile(
          id: user.id,
          authUserId: user.id,
          name: metaName,
          email: user.email ?? '-',
        );
      }
    }

    final profile = AdminProfile.fromMap(adminRow, email: user.email ?? '-');
    if (profile.name.isEmpty && metaName.isNotEmpty) {
      return AdminProfile(
        id: profile.id,
        authUserId: profile.authUserId,
        name: metaName,
        email: profile.email,
      );
    }
    return profile;
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}
