import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/animated_indexed_stack.dart';
import '../../../shared/widgets/top_segment_tabs.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../membership_plans/widgets/plans_tab_view.dart';
import '../../memberships/widgets/memberships_tab_view.dart';
import '../../trainers/widgets/bookings_tab_view.dart';
import '../../trainers/widgets/trainers_tab_view.dart';
import '../widgets/payments_tab_view.dart';

/// Halaman induk menu Transaksi dengan tab atas:
/// Transaksi, Membership, Paket, Booking, Trainer.
/// Posisi tab tersimpan di [transactionsTabIndexProvider] saat berpindah menu.
class TransactionsShellPage extends ConsumerWidget {
  const TransactionsShellPage({super.key});

  static const _tabs = [
    'Transaksi',
    'Membership',
    'Paket',
    'Booking',
    'Trainer',
  ];
  static const _titles = [
    'Transaksi',
    'Membership',
    'Paket Membership',
    'Booking Trainer',
    'Data Trainer',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawSelectedTab = ref.watch(transactionsTabIndexProvider);
    final selectedTab = rawSelectedTab.clamp(0, _tabs.length - 1);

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
                onChanged: (index) => ref
                    .read(transactionsTabIndexProvider.notifier)
                    .setIndex(index),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: AnimatedIndexedStack(
                  index: selectedTab,
                  children: const [
                    PaymentsTabView(),
                    MembershipsTabView(),
                    PlansTabView(),
                    BookingsTabView(),
                    TrainersTabView(),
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
