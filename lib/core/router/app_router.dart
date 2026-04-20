import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/auth_provider.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import '../../screens/rssi/rssi_graph_screen.dart';
import '../../screens/logs/logs_screen.dart';
import '../../screens/access/access_control_screen.dart';
import '../../screens/pin/pin_setup_screen.dart';
import '../../screens/shell/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      // MOCK MODE: Bypass Firebase Auth logic entirely
      return null;
    },
    routes: [
      GoRoute(
        path: '/pin-setup',
        builder: (context, state) => const PinSetupScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/rssi',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RssiGraphScreen(),
            ),
          ),
          GoRoute(
            path: '/logs',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: LogsScreen(),
            ),
          ),
          GoRoute(
            path: '/access',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AccessControlScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
