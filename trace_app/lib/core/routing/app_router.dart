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

import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription _subscription;
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(FirebaseAuth.instance.authStateChanges()),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final path = state.matchedLocation;

      // Let the Splash screen natively handle its own display delay and initial routing.
      if (path == '/splash') {
        return null; 
      }

      final isLoggedIn = authState.valueOrNull != null;
      final isOnLogin = path == '/login' || path == '/register';

      if (!isLoggedIn && !isOnLogin) {
        return '/login';
      }
      if (isLoggedIn && isOnLogin) {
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
        path: '/dashboard/nets/:netId',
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

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      final isLoggedIn = FirebaseAuth.instance.currentUser != null;
      if (isLoggedIn) {
        context.go('/dashboard/home');
      } else {
        context.go('/login');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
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
