/// Model paket membership sesuai tabel `membership_plans`.
class MembershipPlan {
  const MembershipPlan({
    required this.id,
    required this.name,
    required this.durationDays,
    required this.price,
    required this.isActive,
    required this.createdAt,
    this.description,
  });

  final String id;
  final String name;
  final int durationDays;
  final int price;
  final String? description;
  final bool isActive;
  final DateTime createdAt;

  factory MembershipPlan.fromMap(Map<String, dynamic> map) {
    return MembershipPlan(
      id: map['id'] as String,
      name: map['name'] as String,
      durationDays: (map['duration_days'] as num).toInt(),
      price: (map['price'] as num).toInt(),
      description: map['description'] as String?,
      isActive: (map['is_active'] as bool?) ?? true,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  /// Memilih gambar lokal sesuai nama paket (dengan gambar default untuk paket baru).
  String get localImageAsset {
    final lower = name.toLowerCase();
    if (lower.contains('harian')) return 'assets/images/plan_harian.png';
    if (lower.contains('mingguan')) return 'assets/images/plan_mingguan.png';
    if (lower.contains('3 bulan')) return 'assets/images/plan_3_bulan.png';
    if (lower.contains('tahunan')) return 'assets/images/plan_tahunan.png';
    return 'assets/images/plan_bulanan.png';
  }
}
