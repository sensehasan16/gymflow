import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Avatar inisial berwarna untuk Admin, Member, dan Trainer.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    this.radius = 22,
  });

  final String name;
  final double radius;

  static const _palette = [
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
  ];

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Color get _bgColor {
    if (name.trim().isEmpty) return AppColors.secondarySurface;
    final hash = name.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return _palette[hash % _palette.length];
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _bgColor.withValues(alpha: 0.22),
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: radius * 0.68,
          fontWeight: FontWeight.w800,
          color: _bgColor,
        ),
      ),
    );
  }
}
