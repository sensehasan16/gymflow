import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/animated_indexed_stack.dart';
import '../../../shared/widgets/top_segment_tabs.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../trainers/widgets/bookings_tab_view.dart';
import '../../trainers/widgets/trainers_tab_view.dart';
import '../widgets/check_in_history_tab_view.dart';
import '../widgets/qr_scanner_tab_view.dart';

/// Halaman induk menu Scan dengan tab atas: Scan QR, Riwayat, Trainer, Booking.
/// Posisi tab tersimpan di [scanTabIndexProvider] saat berpindah menu.
class ScanShellPage extends ConsumerWidget {
  const ScanShellPage({super.key});

  static const _tabs = ['Scan QR', 'Riwayat', 'Trainer', 'Booking'];
  static const _titles = [
    'Scan QR Check-in',
    'Riwayat Check-in',
    'Data Trainer',
    'Booking Trainer',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(scanTabIndexProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _titles[selectedTab],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TopSegmentTabs(
                tabs: _tabs,
                selectedIndex: selectedTab,
                onChanged: (index) =>
                    ref.read(scanTabIndexProvider.notifier).setIndex(index),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: AnimatedIndexedStack(
                  index: selectedTab,
                  children: const [
                    QrScannerTabView(),
                    CheckInHistoryTabView(),
                    TrainersTabView(),
                    BookingsTabView(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
