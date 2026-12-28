import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/constants/app_colors.dart';

/// Kerangka shimmer loading bergaya tema gelap GymFlow.
/// Menghormati pengaturan kurangi animasi perangkat.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.borderRadius = 20,
  });

  final double height;
  final double width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.border),
      ),
    );

    if (reduceMotion) return box;

    return box
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: 1200.ms,
          color: AppColors.secondarySurface.withValues(alpha: 0.45),
        );
  }
}

/// Kerangka shimmer untuk metrik & kartu Dashboard.
class DashboardShimmer extends StatelessWidget {
  const DashboardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 108)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 108)),
          ],
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: ShimmerBox(height: 108)),
            SizedBox(width: 12),
            Expanded(child: ShimmerBox(height: 108)),
          ],
        ),
        SizedBox(height: 12),
        ShimmerBox(height: 98),
        SizedBox(height: 18),
        ShimmerBox(height: 82),
      ],
    );
  }
}

/// Kerangka shimmer untuk daftar kartu (Member, Transaksi, Laporan).
class ListCardShimmer extends StatelessWidget {
  const ListCardShimmer({
    super.key,
    this.itemCount = 4,
    this.itemHeight = 86,
  });

  final int itemCount;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(
        itemCount,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : 12),
          child: ShimmerBox(height: itemHeight),
        ),
      ),
    );
  }
}
