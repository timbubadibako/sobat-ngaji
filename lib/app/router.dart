import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth.dart';
import '../features/auth/domain/entities/auth_session.dart';
import '../features/evaluation/evaluation.dart';
import '../features/home/home.dart';
import '../features/insight/insight.dart';
import '../features/mushaf/mushaf.dart';
import '../features/practice/practice.dart';
import '../features/profile/profile.dart';
import '../features/recording/recording.dart';
import 'app_shell.dart';
import '../core/config/app_config.dart';
import 'theme.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = ref.watch(_authRouteRefreshProvider);

  void prepareHome(AsyncValue<AuthSession?> authState) {
    if (AppConfig.authBypassEnabled || authState.valueOrNull != null) {
      ref.read(homeControllerProvider.future);
    }
  }

  prepareHome(ref.read(authControllerProvider));
  ref.listen<AsyncValue<AuthSession?>>(authControllerProvider, (_, next) {
    prepareHome(next);
  });

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.uri.path;
      final isAuthRoute = location == '/login' || location == '/signup';
      final isSplashRoute = location == '/splash';

      if (isSplashRoute && !AppConfig.splashBypassEnabled) {
        return null;
      }

      if (AppConfig.authBypassEnabled) {
        return isSplashRoute || isAuthRoute ? '/home' : null;
      }

      return authState.when(
        loading: () => isSplashRoute ? null : '/splash',
        error: (_, _) => isAuthRoute ? null : '/login',
        data: (session) {
          final isAuthenticated = session != null;

          if (!isAuthenticated) {
            return isAuthRoute ? null : '/login';
          }

          if (isSplashRoute || isAuthRoute) {
            return '/home';
          }

          return null;
        },
      );
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const SplashScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _authTransitionPage(state: state, child: const LoginScreen()),
      ),
      GoRoute(
        path: '/signup',
        pageBuilder: (context, state) =>
            _authTransitionPage(state: state, child: const SignupScreen()),
      ),
      GoRoute(
        path: '/mushaf/reader',
        pageBuilder: (context, state) {
          final pageStr = state.uri.queryParameters['page'];
          final page = int.tryParse(pageStr ?? '') ?? 1;
          return _smoothPage(
            state: state,
            child: MushafReaderScreen(initialPage: page),
          );
        },
      ),
      ShellRoute(
        pageBuilder: (context, state, child) => NoTransitionPage(
          key: state.pageKey,
          child: AppShell(child: child),
        ),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) =>
                NoTransitionPage(key: state.pageKey, child: const HomeScreen()),
          ),
          GoRoute(
            path: '/mushaf',
            pageBuilder: (context, state) =>
                NoTransitionPage(key: state.pageKey, child: const QuranIndexScreen()),
          ),
          GoRoute(
            path: '/practice',
            pageBuilder: (context, state) =>
                _smoothPage(state: state, child: const PracticeScreen()),
            routes: [
              GoRoute(
                path: ':practiceId',
                pageBuilder: (context, state) {
                  final practiceId = state.pathParameters['practiceId']!;
                  return _smoothPage(
                    state: state,
                    child: PracticeDetailScreen(practiceId: practiceId),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            path: '/recording/:practiceId',
            pageBuilder: (context, state) {
              final practiceId = state.pathParameters['practiceId']!;
              return _smoothPage(
                state: state,
                child: RecordingScreen(practiceId: practiceId),
              );
            },
          ),
          GoRoute(
            path: '/evaluation/:resultId',
            pageBuilder: (context, state) {
              final resultId = state.pathParameters['resultId']!;
              return _smoothPage(
                state: state,
                child: EvaluationResultScreen(resultId: resultId),
              );
            },
          ),
          GoRoute(
            path: '/insight',
            pageBuilder: (context, state) =>
                NoTransitionPage(key: state.pageKey, child: const InsightScreen()),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) =>
                NoTransitionPage(key: state.pageKey, child: const ProfileScreen()),
          ),
        ],
      ),
    ],
  );
});

CustomTransitionPage<void> _authTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }

      final isSignup = state.matchedLocation == '/signup';
      final slideOffset = isSignup ? const Offset(0.08, 0) : const Offset(-0.08, 0);

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOutCubic,
      );

      return FadeTransition(
        opacity: Tween<double>(begin: 0.0, end: 1.0).animate(curved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: slideOffset,
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

CustomTransitionPage<void> _smoothPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: AppMotion.slow,
    reverseTransitionDuration: AppMotion.slow,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }

      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeOut,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.015),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final _authRouteRefreshProvider = Provider<Listenable>((ref) {
  return _AuthRouteRefreshNotifier(ref);
});

class _AuthRouteRefreshNotifier extends ChangeNotifier {
  _AuthRouteRefreshNotifier(this._ref) {
    _ref.listen<AsyncValue<AuthSession?>>(
      authControllerProvider,
      (previous, next) => notifyListeners(),
    );
  }

  final Ref _ref;
}
