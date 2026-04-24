import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/dashboard/dashboard_shell.dart';
import '../../features/dashboard/home_map_screen.dart';
import '../../features/nets/net_list_screen.dart';
import '../../features/nets/net_detail_screen.dart';
import '../../features/nets/add_net_screen.dart';
import '../../features/alerts/alerts_screen.dart';
import '../../features/geofence/geofence_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/navigation_screen/navigation_screen.dart';
import '../../shared/providers/app_providers.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      // Hackathon quick fix: bypass auth flow securely
      const isLoggedIn = true;
      const isLoading = false;
      final path = state.matchedLocation;

      if (isLoading) return '/splash';

      if (!isLoggedIn) {
        if (path == '/splash') return '/login';
        if (path == '/login' || path == '/register') {
          return null;
        }
        return '/login';
      }

      // Logged in — redirect away from auth screens
      if (path == '/login' || path == '/register' || path == '/splash') {
        return '/dashboard/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => DashboardShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard/home',
            builder: (context, state) => const HomeMapScreen(),
          ),
          GoRoute(
            path: '/dashboard/nets',
            builder: (context, state) => const NetListScreen(),
          ),
          GoRoute(
            path: '/dashboard/alerts',
            builder: (context, state) => const AlertsScreen(),
          ),
          GoRoute(
            path: '/dashboard/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/nets/add',
        builder: (context, state) => const AddNetScreen(),
      ),
      GoRoute(
        path: '/nets/:netId',
        builder: (context, state) {
          final netId = state.pathParameters['netId']!;
          return NetDetailScreen(netId: netId);
        },
      ),
      GoRoute(
        path: '/geofences',
        builder: (context, state) => const GeofenceScreen(),
      ),
      GoRoute(
        path: '/history/:deviceId',
        builder: (context, state) {
          final deviceId = state.pathParameters['deviceId']!;
          final netName = state.uri.queryParameters['netName'] ?? 'Net';
          return HistoryScreen(deviceId: deviceId, netName: netName);
        },
      ),
      GoRoute(
        path: '/navigate/:netId',
        builder: (context, state) {
          final netId = state.pathParameters['netId']!;
          return NavigationScreen(netId: netId);
        },
      ),
    ],
  );
});

// ─── Splash Screen ────────────────────────────────────────────────────────
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF080E1A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated logo
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: child,
                );
              },
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFF00D9FF), Color(0xFF004D6D)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00D9FF).withOpacity(0.5),
                      blurRadius: 40,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.waves_rounded,
                  color: Colors.white,
                  size: 52,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'TRACE',
              style: TextStyle(
                color: Color(0xFF00D9FF),
                fontSize: 36,
                fontWeight: FontWeight.w800,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Smart Ghost Net Tracker',
              style: TextStyle(
                color: Color(0xFF7FA8C9),
                fontSize: 14,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 60),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF00D9FF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
