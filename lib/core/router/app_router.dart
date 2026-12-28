import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/register_page.dart';
import '../../features/check_in/data/check_in_models.dart';
import '../../features/check_in/pages/scan_result_page.dart';
import '../../features/check_in/pages/scan_shell_page.dart';
import '../../features/dashboard/pages/dashboard_page.dart';
import '../../features/dashboard/pages/needs_action_page.dart';
import '../../features/members/pages/member_detail_page.dart';
import '../../features/members/pages/member_form_page.dart';
import '../../features/members/pages/members_page.dart';
import '../../features/payments/pages/transaction_detail_page.dart';
import '../../features/payments/pages/transactions_shell_page.dart';
import '../../features/reports/pages/reports_page.dart';
import '../../features/splash/pages/splash_page.dart';
import '../../features/trainers/pages/booking_detail_page.dart';
import '../../shared/providers/supabase_provider.dart';
import '../../shared/widgets/main_shell_page.dart';
import '../config/env_config.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Provider router utama aplikasi GymFlow.
final appRouterProvider = Provider<GoRouter>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final refreshListenable = _AuthRefreshListenable(
    client?.auth.onAuthStateChange,
  );
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final splashDone = ref.read(splashCompletedProvider);
      final isSplash = state.matchedLocation == '/splash';

      if (!splashDone) {
        return isSplash ? null : '/splash';
      }

      if (isSplash) {
        if (!EnvConfig.isConfigured || client == null) return '/';
        return client.auth.currentSession != null ? '/' : '/login';
      }

      if (!EnvConfig.isConfigured || client == null) {
        return null;
      }

      final isLoggedIn = client.auth.currentSession != null;
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (!isLoggedIn && !isAuthRoute) {
        return '/login';
      }
      if (isLoggedIn && isAuthRoute) {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: '/perlu-tindakan',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NeedsActionPage(),
      ),
      GoRoute(
        path: '/member/tambah',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MemberFormPage(),
      ),
      GoRoute(
        path: '/member/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => MemberFormPage(
          memberId: state.pathParameters['id'],
        ),
      ),
      GoRoute(
        path: '/member/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => MemberDetailPage(
          memberId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/transaksi/detail/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TransactionDetailPage(
          paymentId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/booking/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => BookingDetailPage(
          bookingId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/scan/berhasil',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ScanResultPage(
          isSuccess: true,
          result: state.extra as CheckInResult?,
        ),
      ),
      GoRoute(
        path: '/scan/ditolak',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ScanResultPage(
          isSuccess: false,
          result: state.extra as CheckInResult?,
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellPage(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const DashboardPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/member',
                builder: (context, state) => const MembersPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scan',
                builder: (context, state) => const ScanShellPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transaksi',
                builder: (context, state) => const TransactionsShellPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/laporan',
                builder: (context, state) => const ReportsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Stream<dynamic>? stream) {
    if (stream != null) {
      _subscription = stream.listen((_) => notifyListeners());
    }
  }

  StreamSubscription<dynamic>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
