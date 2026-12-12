// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth.dart';
import '../features/explore.dart';
import '../features/home.dart';
import '../features/jobs.dart';
import '../features/notifications.dart';
import '../features/onboarding.dart';
import '../features/profile.dart';
import '../features/provider_detail.dart';
import '../features/wallet.dart';
import '../state/providers.dart';
import 'shell.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/auth';
  static const signup = '/auth/signup';
  static const otp = '/auth/otp';
  static const home = '/home';
  static const explore = '/explore';
  static const jobs = '/jobs';
  static const me = '/me';
  static const notifications = '/notifications';
  static const wallet = '/wallet';
  static const postJob = '/post-job';
  static const editProfile = '/me/edit';
  static const portfolio = '/me/portfolio';
  static const myReviews = '/me/reviews';
  static String provider(String profileId) => '/provider/$profileId';
  static String job(String id) => '/job/$id';
}

/// Notifie go_router quand la session ou l'onboarding changent.
class _RouterRefresh extends ChangeNotifier {
  _RouterRefresh(Ref ref) {
    ref.listen(authProvider, (_, __) => notifyListeners());
    ref.listen(onboardingSeenProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.home,
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final auth = ref.read(authProvider);
      if (auth.isLoading && !auth.hasValue) return loc == Routes.splash ? null : Routes.splash;

      final loggedIn = auth.valueOrNull != null;
      final inAuth = loc.startsWith('/auth');
      if (!loggedIn) {
        if (!ref.read(onboardingSeenProvider)) return loc == Routes.onboarding ? null : Routes.onboarding;
        return inAuth ? null : Routes.login;
      }
      if (inAuth || loc == Routes.splash || loc == Routes.onboarding) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, __) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, __) => const OnboardingScreen()),
      GoRoute(
        path: Routes.login,
        builder: (_, __) => const LoginScreen(),
        routes: [
          GoRoute(path: 'signup', builder: (_, __) => const SignupScreen()),
          GoRoute(path: 'otp', builder: (_, __) => const OtpScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.explore, builder: (_, __) => const ExploreScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.jobs, builder: (_, __) => const MyJobsScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.me, builder: (_, __) => const ProfileScreen())]),
        ],
      ),
      GoRoute(path: Routes.notifications, builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: Routes.wallet, builder: (_, __) => const WalletScreen()),
      GoRoute(path: Routes.postJob, builder: (_, __) => const PostJobScreen()),
      GoRoute(path: Routes.editProfile, builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: Routes.portfolio, builder: (_, __) => const PortfolioScreen()),
      GoRoute(path: Routes.myReviews, builder: (_, __) => const MyReviewsScreen()),
      GoRoute(path: '/provider/:id', builder: (_, s) => ProviderDetailScreen(profileId: s.pathParameters['id']!, phone: s.extra as String?)),
      GoRoute(path: '/job/:id', builder: (_, s) => JobDetailScreen(jobId: s.pathParameters['id']!)),
    ],
  );
});
