// flutter/material.dart est déprécié (Flutter ≥ 3.47) au profit du paquet material_ui,
// mais ce dernier duplique ThemeData & co. : incompatible avec google_fonts/go_router.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api/api_client.dart';
import '../core/api/token_store.dart';
import '../data/models.dart';
import '../data/repositories.dart';

// ─── Infrastructure ──────────────────────────────────────────────────────────

/// Surchargé dans main() avec l'instance chargée au démarrage.
final sharedPrefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError());

final tokenStoreProvider = Provider<TokenStore>((_) => TokenStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    ref.watch(tokenStoreProvider),
    // Refresh JWT impossible → retour à l'écran de connexion.
    onSessionExpired: () => ref.read(authProvider.notifier).onSessionExpired(),
  );
});

final authRepoProvider = Provider((ref) => AuthRepository(ref.watch(apiClientProvider)));
final profilesRepoProvider = Provider((ref) => ProfilesRepository(ref.watch(apiClientProvider)));
final jobsRepoProvider = Provider((ref) => JobsRepository(ref.watch(apiClientProvider)));
final reviewsRepoProvider = Provider((ref) => ReviewsRepository(ref.watch(apiClientProvider)));
final notificationsRepoProvider = Provider((ref) => NotificationsRepository(ref.watch(apiClientProvider)));
final paymentsRepoProvider = Provider((ref) => PaymentsRepository(ref.watch(apiClientProvider)));

// ─── Préférences ─────────────────────────────────────────────────────────────

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final v = ref.watch(sharedPrefsProvider).getString(_key);
    return ThemeMode.values.firstWhere((m) => m.name == v, orElse: () => ThemeMode.system);
  }

  void set(ThemeMode mode) {
    state = mode;
    ref.read(sharedPrefsProvider).setString(_key, mode.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class OnboardingController extends Notifier<bool> {
  static const _key = 'onboarding_seen';
  @override
  bool build() => ref.watch(sharedPrefsProvider).getBool(_key) ?? false;
  void markSeen() {
    state = true;
    ref.read(sharedPrefsProvider).setBool(_key, true);
  }
}

final onboardingSeenProvider = NotifierProvider<OnboardingController, bool>(OnboardingController.new);

// ─── Authentification ────────────────────────────────────────────────────────

/// Demande d'OTP en cours (entre l'écran téléphone et l'écran code).
class OtpRequest {
  const OtpRequest({required this.phone, required this.isRegister, this.firstName, this.lastName, this.role});
  final String phone;
  final bool isRegister;
  final String? firstName;
  final String? lastName;
  final UserRole? role;
}

final pendingOtpProvider = StateProvider<OtpRequest?>((_) => null);

/// Utilisateur connecté (null = non connecté). `loading` pendant la restauration de session.
class AuthController extends AsyncNotifier<AppUser?> {
  TokenStore get _tokens => ref.read(tokenStoreProvider);
  AuthRepository get _repo => ref.read(authRepoProvider);

  @override
  Future<AppUser?> build() async {
    if (await _tokens.access == null) return null;
    try {
      return await _repo.me();
    } catch (_) {
      // Jeton invalide et refresh impossible : session nettoyée par ApiClient.
      return null;
    }
  }

  Future<void> requestOtp(OtpRequest req) async {
    if (req.isRegister) {
      await _repo.requestRegister(
        phone: req.phone,
        firstName: req.firstName!,
        lastName: req.lastName!,
        role: req.role!,
      );
    } else {
      await _repo.requestLogin(req.phone);
    }
    ref.read(pendingOtpProvider.notifier).state = req;
  }

  Future<void> verify(String code) async {
    final req = ref.read(pendingOtpProvider);
    if (req == null) throw StateError('Aucune demande de code en cours.');
    final session = await _repo.verify(phone: req.phone, code: code, isRegister: req.isRegister);
    await _tokens.save(access: session.access, refresh: session.refresh);
    ref.read(pendingOtpProvider.notifier).state = null;
    state = AsyncData(session.user);
  }

  Future<void> updateName({required String firstName, required String lastName}) async {
    final user = await _repo.updateMe(firstName: firstName, lastName: lastName);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    final refresh = await _tokens.refresh;
    if (refresh != null) {
      try {
        await _repo.logout(refresh);
      } catch (_) {/* le jeton sera de toute façon supprimé localement */}
    }
    await _tokens.clear();
    _invalidateUserData();
    state = const AsyncData(null);
  }

  void onSessionExpired() {
    if (state.valueOrNull == null) return;
    _invalidateUserData();
    state = const AsyncData(null);
  }

  void _invalidateUserData() {
    for (final p in <ProviderOrFamily>[myJobsProvider, assignedJobsProvider, myProfileProvider, notificationsProvider, transactionsProvider]) {
      ref.invalidate(p);
    }
  }
}

final authProvider = AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authProvider).valueOrNull);

// ─── Catalogue public ────────────────────────────────────────────────────────

final categoriesProvider = FutureProvider<List<Category>>((ref) => ref.watch(profilesRepoProvider).categories());

final topProvidersProvider = FutureProvider.autoDispose<List<ProviderProfile>>((ref) async {
  final page = await ref.watch(profilesRepoProvider).list(pageSize: 8);
  return page.results;
});

/// Clé de recherche de prestataires (les records ont une égalité structurelle).
typedef ProviderQuery = ({String search, String? categoryId, bool availableOnly, bool verifiedOnly, String ordering});

final providerSearchProvider =
    FutureProvider.autoDispose.family<Paginated<ProviderProfile>, ProviderQuery>((ref, q) {
  return ref.watch(profilesRepoProvider).list(
        search: q.search,
        categoryId: q.categoryId,
        availability: q.availableOnly ? Availability.available : null,
        verifiedOnly: q.verifiedOnly,
        ordering: q.ordering,
      );
});

typedef JobQuery = ({String search, String? categoryId});

final openJobsProvider = FutureProvider.autoDispose.family<Paginated<Job>, JobQuery>((ref, q) {
  return ref.watch(jobsRepoProvider).open(search: q.search, categoryId: q.categoryId);
});

final profileDetailProvider = FutureProvider.autoDispose.family<ProviderProfile, String>(
  (ref, id) => ref.watch(profilesRepoProvider).detail(id),
);

/// Avis reçus par un utilisateur (User.id). Nécessite d'être connecté côté API.
final reviewsForUserProvider = FutureProvider.autoDispose.family<List<Review>, String>((ref, userId) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  final page = await ref.watch(reviewsRepoProvider).list(revieweeUserId: userId);
  return page.results;
});

// ─── Données de l'utilisateur connecté ───────────────────────────────────────

final myJobsProvider = FutureProvider<List<Job>>((ref) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  return (await ref.watch(jobsRepoProvider).mine()).results;
});

final assignedJobsProvider = FutureProvider<List<Job>>((ref) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  return (await ref.watch(jobsRepoProvider).assigned()).results;
});

final jobDetailProvider = FutureProvider.autoDispose.family<Job, String>(
  (ref, id) => ref.watch(jobsRepoProvider).detail(id),
);

final myProfileProvider = FutureProvider<ProviderProfile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null || !user.isProvider) return null;
  return ref.watch(profilesRepoProvider).me();
});

/// L'utilisateur a-t-il déjà noté cette mission ?
final hasReviewedProvider = FutureProvider.autoDispose.family<bool, String>((ref, jobId) async {
  final me = ref.watch(currentUserProvider);
  if (me == null) return false;
  final page = await ref.watch(reviewsRepoProvider).list(jobId: jobId, pageSize: 10);
  return page.results.any((r) => r.reviewerId == me.id);
});

class NotificationsController extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() async {
    if (ref.watch(currentUserProvider) == null) return const [];
    return (await ref.read(notificationsRepoProvider).list()).results;
  }

  Future<void> markRead(String id) async {
    final list = state.valueOrNull ?? const [];
    state = AsyncData([for (final n in list) n.id == id ? n.copyWith(isRead: true) : n]);
    try {
      await ref.read(notificationsRepoProvider).markRead(id);
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    final list = state.valueOrNull ?? const [];
    state = AsyncData([for (final n in list) n.copyWith(isRead: true)]);
    try {
      await ref.read(notificationsRepoProvider).markAllRead();
    } catch (_) {}
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, List<AppNotification>>(NotificationsController.new);

final unreadCountProvider = Provider<int>(
  (ref) => (ref.watch(notificationsProvider).valueOrNull ?? const []).where((n) => !n.isRead).length,
);

final transactionsProvider = FutureProvider<List<Transaction>>((ref) async {
  if (ref.watch(currentUserProvider) == null) return const [];
  return (await ref.watch(paymentsRepoProvider).list()).results;
});
