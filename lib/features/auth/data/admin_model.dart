/// Model profil admin dari tabel `admins` dan Supabase Auth.
class AdminProfile {
  const AdminProfile({
    required this.id,
    required this.authUserId,
    required this.name,
    required this.email,
  });

  final String id;
  final String authUserId;
  final String name;
  final String email;

  factory AdminProfile.fromMap(Map<String, dynamic> map, {required String email}) {
    return AdminProfile(
      id: map['id'] as String,
      authUserId: map['auth_user_id'] as String,
      name: ((map['name'] as String?) ?? '').trim(),
      email: email,
    );
  }
}
