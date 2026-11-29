import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/check_email_screen.dart';
import '../../features/auth/presentation/landing_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/auth/presentation/verify_screen.dart';
import '../../features/profile/presentation/profile_settings_screen.dart';
import '../api/session.dart';

// The router is the one place that composes features; features still never import each other.

/// Where the app opens; tests override it, the web build follows the URL.
final initialLocationProvider = Provider<String>((ref) => '/');

const _publicPaths = {'/', '/sign-up', '/check-email', '/verify', '/login'};
const _signedInHome = '/settings'; // shortcut: becomes /timeline with #14

final routerProvider = Provider<GoRouter>((ref) {
  final changes = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => changes.value++);
  ref.onDispose(changes.dispose);

  return GoRouter(
    initialLocation: ref.read(initialLocationProvider),
    refreshListenable: changes,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final path = state.matchedLocation;
      final public = _publicPaths.contains(path);
      if (session.isLoading) {
        // Public pages render at once (cold-load budget); private ones wait for the session.
        return public || path == '/loading' ? null : '/loading?from=${Uri.encodeComponent(state.uri.toString())}';
      }
      final signedIn = session.value != null;
      if (path == '/loading') return signedIn ? (state.uri.queryParameters['from'] ?? _signedInHome) : '/login';
      if (!signedIn && !public) return '/login';
      if (signedIn && const {'/', '/login', '/sign-up'}.contains(path)) return _signedInHome;
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const LandingScreen()),
      GoRoute(path: '/sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(path: '/check-email', builder: (_, _) => const CheckEmailScreen()),
      GoRoute(path: '/verify', builder: (_, s) => VerifyScreen(token: s.uri.queryParameters['token'] ?? '')),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/loading', builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/settings', builder: (_, _) => const ProfileSettingsScreen()),
    ],
  );
});
