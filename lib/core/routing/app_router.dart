import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai_assistant/presentation/assistant_screen.dart';
import '../../features/auth/presentation/check_email_screen.dart';
import '../../features/capsule_details/presentation/capsule_details_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/landing_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/sign_up_screen.dart';
import '../../features/auth/presentation/verify_screen.dart';
import '../../features/capsule_editor/presentation/editor_screen.dart';
import '../../features/notifications/presentation/notification_bell.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/profile_settings_screen.dart';
import '../../features/timeline/presentation/timeline_screen.dart';
import '../api/session.dart';

// The router is the one place that composes features; features still never import each other.

/// Where the app opens; tests override it, the web build follows the URL.
final initialLocationProvider = Provider<String>((ref) => '/');

const _publicPaths = {'/', '/sign-up', '/check-email', '/verify', '/login', '/forgot-password', '/reset-password'};
const _signedInHome = '/timeline';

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
      GoRoute(path: '/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: '/reset-password', builder: (_, s) => ResetPasswordScreen(token: s.uri.queryParameters['token'] ?? '')),
      GoRoute(path: '/loading', builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      // Signed-in pages share a top bar with the bell.
      ShellRoute(
        builder: (context, state, child) => Scaffold(
          appBar: AppBar(
            title: const Text('TimeCapsule'),
            actions: [
              IconButton(tooltip: 'Timeline', onPressed: () => context.go('/timeline'), icon: const Icon(Icons.home_rounded)),
              const NotificationBell(),
              IconButton(tooltip: 'Profile settings', onPressed: () => context.go('/settings'), icon: const Icon(Icons.person_rounded)),
            ],
          ),
          body: child,
        ),
        routes: [
          GoRoute(path: '/timeline', builder: (_, _) => const TimelineScreen()),
          GoRoute(path: '/settings', builder: (_, _) => const ProfileSettingsScreen()),
          GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: '/capsules/new', builder: (_, _) => const EditorScreen()),
          GoRoute(path: '/capsules/:id/edit', builder: (_, s) => EditorScreen(id: s.pathParameters['id'])),
          GoRoute(path: '/capsules/:id', builder: (_, s) => CapsuleDetailsScreen(id: s.pathParameters['id']!)),
        ],
      ),
      // Pushed by the editor; pops with the chosen text.
      GoRoute(path: '/ai-assistant', builder: (_, _) => const AssistantScreen()),
    ],
  );
});
