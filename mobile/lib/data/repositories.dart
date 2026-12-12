import 'package:dio/dio.dart';

import '../core/api/api_client.dart';
import '../core/config.dart';
import 'models.dart';

typedef Json = Map<String, dynamic>;

/// Normalise un numéro malien au format +223XXXXXXXX (comme le backend).
String normalizePhone(String input) {
  final digits = input.replaceAll(RegExp(r'[^\d+]'), '');
  if (digits.startsWith('+')) return digits;
  if (digits.startsWith('00')) return '+${digits.substring(2)}';
  if (digits.startsWith('223') && digits.length == 11) return '+$digits';
  return '${AppConfig.phonePrefix}$digits';
}

// ─── Auth : /api/v1/auth/ ────────────────────────────────────────────────────

class AuthRepository {
  AuthRepository(this._api);
  final ApiClient _api;

  /// POST /auth/register/ → envoie un OTP (purpose = register).
  Future<void> requestRegister({
    required String phone,
    required String firstName,
    required String lastName,
    required UserRole role,
  }) =>
      _api.post('/auth/register/', (_) {}, auth: false, data: {
        'phone_number': normalizePhone(phone),
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
        'role': role.name, // 'client' | 'provider' (minuscules)
      });

  /// POST /auth/login/ → envoie un OTP (purpose = login).
  Future<void> requestLogin(String phone) =>
      _api.post('/auth/login/', (_) {}, auth: false, data: {'phone_number': normalizePhone(phone)});

  /// POST /auth/{register|login}/verify/ → JWT + utilisateur.
  /// Le backend force lui-même `purpose` selon l'endpoint.
  Future<AuthSession> verify({required String phone, required String code, required bool isRegister}) =>
      _api.post(
        isRegister ? '/auth/register/verify/' : '/auth/login/verify/',
        (d) => AuthSession.fromJson(d as Json),
        auth: false,
        data: {'phone_number': normalizePhone(phone), 'code': code},
      );

  Future<AppUser> me() => _api.get('/auth/me/', (d) => AppUser.fromJson(d as Json));

  Future<AppUser> updateMe({String? firstName, String? lastName, String? email}) =>
      _api.patch('/auth/me/', (d) => AppUser.fromJson(d as Json), data: {
        if (firstName != null) 'first_name': firstName.trim(),
        if (lastName != null) 'last_name': lastName.trim(),
        if (email != null) 'email': email.trim().isEmpty ? null : email.trim(),
      });

  Future<void> logout(String refresh) => _api.post('/auth/logout/', (_) {}, data: {'refresh': refresh});
}

// ─── Profils : /api/v1/profiles/ ─────────────────────────────────────────────

class ProfilesRepository {
  ProfilesRepository(this._api);
  final ApiClient _api;

  Future<Paginated<ProviderProfile>> list({
    String? search,
    String? categoryId,
    String? city,
    Availability? availability,
    double? minRating,
    bool? verifiedOnly,
    String ordering = '-avg_rating',
    int page = 1,
    int pageSize = 20,
  }) =>
      _api.get(
        '/profiles/',
        (d) => Paginated.fromJson(d, ProviderProfile.fromJson),
        auth: false,
        query: {
          'search': search,
          'category': categoryId,
          'city': city,
          'availability': availability?.name,
          'min_rating': minRating,
          'is_verified': verifiedOnly == true ? 'true' : null,
          'ordering': ordering,
          'page': page,
          'page_size': pageSize,
        },
      );

  Future<ProviderProfile> detail(String profileId) =>
      _api.get('/profiles/$profileId/', (d) => ProviderProfile.fromJson(d as Json), auth: false);

  Future<ProviderProfile> me() => _api.get('/profiles/me/', (d) => ProviderProfile.fromJson(d as Json));

  Future<ProviderProfile> updateMe(Json data) =>
      _api.patch('/profiles/me/', (d) => ProviderProfile.fromJson(d as Json), data: data);

  Future<PortfolioItem> addPortfolio({required List<int> bytes, required String fileName, String? title}) {
    final form = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: fileName),
      if (title != null && title.isNotEmpty) 'title': title,
    });
    return _api.post('/profiles/me/portfolio/', (d) => PortfolioItem.fromJson(d as Json), data: form);
  }

  Future<List<Category>> categories() => _api.get(
        '/profiles/categories/',
        (d) => (d as List).cast<Json>().map(Category.fromJson).toList(),
        auth: false,
      );
}

// ─── Missions : /api/v1/jobs/ ────────────────────────────────────────────────

class JobsRepository {
  JobsRepository(this._api);
  final ApiClient _api;

  Future<Paginated<Job>> open({String? search, String? categoryId, String? city, int page = 1}) => _api.get(
        '/jobs/',
        (d) => Paginated.fromJson(d, Job.fromJson),
        auth: false,
        query: {
          'status': 'open',
          'search': search,
          'category': categoryId,
          'city': city,
          'ordering': '-created_at',
          'page': page,
        },
      );

  /// Missions publiées par le client connecté (tous statuts).
  Future<Paginated<Job>> mine() => _api.get('/jobs/my-jobs/', (d) => Paginated.fromJson(d, Job.fromJson));

  /// Missions assignées au prestataire connecté.
  Future<Paginated<Job>> assigned() => _api.get('/jobs/assigned/', (d) => Paginated.fromJson(d, Job.fromJson));

  Future<Job> detail(String id) => _api.get('/jobs/$id/', (d) => Job.fromJson(d as Json));

  Future<void> create(Json data) => _api.post('/jobs/', (_) {}, data: data);

  Future<void> apply(String jobId, {String? coverLetter, int? proposedPrice, DateTime? availableDate}) =>
      _api.post('/jobs/$jobId/apply/', (_) {}, data: {
        if (coverLetter != null && coverLetter.isNotEmpty) 'cover_letter': coverLetter,
        if (proposedPrice != null) 'proposed_price': proposedPrice,
        if (availableDate != null) 'available_date': availableDate.toIso8601String().substring(0, 10),
      });

  Future<void> accept(String jobId, String appId) => _api.patch('/jobs/$jobId/applications/$appId/accept/', (_) {});
  Future<void> reject(String jobId, String appId) => _api.patch('/jobs/$jobId/applications/$appId/reject/', (_) {});
  Future<void> complete(String jobId) => _api.patch('/jobs/$jobId/complete/', (_) {});
  Future<void> cancel(String jobId) => _api.patch('/jobs/$jobId/cancel/', (_) {});
}

// ─── Avis : /api/v1/reviews/ ─────────────────────────────────────────────────

class ReviewsRepository {
  ReviewsRepository(this._api);
  final ApiClient _api;

  Future<Paginated<Review>> list({String? revieweeUserId, String? jobId, int pageSize = 20}) => _api.get(
        '/reviews/',
        (d) => Paginated.fromJson(d, Review.fromJson),
        query: {'reviewee': revieweeUserId, 'job': jobId, 'page_size': pageSize},
      );

  Future<void> create({
    required String jobId,
    required String revieweeUserId,
    required int rating,
    String? comment,
  }) =>
      _api.post('/reviews/', (_) {}, data: {
        'job': jobId,
        'reviewee': revieweeUserId,
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      });
}

// ─── Notifications : /api/v1/notifications/ ──────────────────────────────────

class NotificationsRepository {
  NotificationsRepository(this._api);
  final ApiClient _api;

  Future<Paginated<AppNotification>> list() =>
      _api.get('/notifications/', (d) => Paginated.fromJson(d, AppNotification.fromJson));
  Future<void> markRead(String id) => _api.patch('/notifications/$id/read/', (_) {});
  Future<void> markAllRead() => _api.patch('/notifications/read-all/', (_) {});
}

// ─── Paiements : /api/v1/payments/ ───────────────────────────────────────────

class PaymentsRepository {
  PaymentsRepository(this._api);
  final ApiClient _api;

  Future<Paginated<Transaction>> list({int pageSize = 50}) =>
      _api.get('/payments/', (d) => Paginated.fromJson(d, Transaction.fromJson), query: {'page_size': pageSize});
}
