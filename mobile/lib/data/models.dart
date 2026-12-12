// Modèles alignés sur les sérialiseurs Django de BaaraLink.
// Les DecimalField (avg_rating, latitude…) arrivent sous forme de chaînes.

double _d(dynamic v) => v == null ? 0 : (v is num ? v.toDouble() : double.tryParse(v.toString()) ?? 0);
int? _iOrNull(dynamic v) => v == null ? null : (v is num ? v.toInt() : int.tryParse(v.toString()));
int _i(dynamic v) => _iOrNull(v) ?? 0;
String _s(dynamic v) => v?.toString() ?? '';
String? _sOrNull(dynamic v) => (v == null || v.toString().isEmpty) ? null : v.toString();
DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());

class Paginated<T> {
  const Paginated({required this.count, required this.results, this.next});
  final int count;
  final List<T> results;
  final String? next;
  bool get hasMore => next != null;

  factory Paginated.fromJson(dynamic json, T Function(Map<String, dynamic>) item) {
    if (json is List) {
      final list = json.cast<Map<String, dynamic>>().map(item).toList();
      return Paginated(count: list.length, results: list);
    }
    final m = json as Map<String, dynamic>;
    return Paginated(
      count: _i(m['count']),
      next: m['next'] as String?,
      results: (m['results'] as List).cast<Map<String, dynamic>>().map(item).toList(),
    );
  }
}

// ─── Utilisateur ─────────────────────────────────────────────────────────────

enum UserRole {
  client('Client'),
  provider('Prestataire'),
  admin('Administrateur');

  const UserRole(this.label);
  final String label;
  static UserRole parse(dynamic v) =>
      UserRole.values.firstWhere((r) => r.name == v?.toString().toLowerCase(), orElse: () => UserRole.client);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.phone,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.email,
  });

  final String id;
  final String phone;
  final String firstName;
  final String lastName;
  final UserRole role;
  final String? email;

  String get fullName => '$firstName $lastName'.trim();
  bool get isProvider => role == UserRole.provider;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: _s(j['id']),
        phone: _s(j['phone_number']),
        firstName: _s(j['first_name']),
        lastName: _s(j['last_name']),
        role: UserRole.parse(j['role']),
        email: _sOrNull(j['email']),
      );
}

class AuthSession {
  const AuthSession({required this.access, required this.refresh, required this.user});
  final String access;
  final String refresh;
  final AppUser user;

  factory AuthSession.fromJson(Map<String, dynamic> j) => AuthSession(
        access: j['access'] as String,
        refresh: j['refresh'] as String,
        user: AppUser.fromJson(j['user'] as Map<String, dynamic>),
      );
}

// ─── Catégories & profils ────────────────────────────────────────────────────

class Skill {
  const Skill({required this.id, required this.name});
  final String id;
  final String name;
  factory Skill.fromJson(Map<String, dynamic> j) => Skill(id: _s(j['id']), name: _s(j['name']));
}

class Category {
  const Category({required this.id, required this.name, this.icon = '', this.skills = const []});
  final String id;
  final String name;
  final String icon;
  final List<Skill> skills;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: _s(j['id']),
        name: _s(j['name']),
        icon: _s(j['icon']),
        skills: ((j['skills'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Skill.fromJson).toList(),
      );
}

enum Availability {
  available('Disponible'),
  busy('Occupé'),
  unavailable('Indisponible');

  const Availability(this.label);
  final String label;
  static Availability parse(dynamic v) =>
      Availability.values.firstWhere((a) => a.name == v, orElse: () => Availability.available);
}

enum ExperienceLevel {
  beginner('Débutant', '< 1 an'),
  intermediate('Intermédiaire', '1–3 ans'),
  experienced('Expérimenté', '3–5 ans'),
  expert('Expert', '5+ ans');

  const ExperienceLevel(this.label, this.range);
  final String label;
  final String range;
  static ExperienceLevel parse(dynamic v) =>
      ExperienceLevel.values.firstWhere((e) => e.name == v, orElse: () => ExperienceLevel.beginner);
}

class PortfolioItem {
  const PortfolioItem({required this.id, required this.image, this.title = '', this.description = ''});
  final String id;
  final String image;
  final String title;
  final String description;
  factory PortfolioItem.fromJson(Map<String, dynamic> j) => PortfolioItem(
        id: _s(j['id']),
        image: _s(j['image']),
        title: _s(j['title']),
        description: _s(j['description']),
      );
}

/// Profil prestataire. La liste (`ProfileListSerializer`) renvoie les catégories
/// par nom ; le détail (`ProfileDetailSerializer`) renvoie des objets complets.
class ProviderProfile {
  const ProviderProfile({
    required this.id,
    required this.userId,
    required this.name,
    this.phone,
    this.avatar,
    this.city = '',
    this.district = '',
    this.categoryNames = const [],
    this.categories = const [],
    this.skills = const [],
    this.avgRating = 0,
    this.totalReviews = 0,
    this.completedMissions = 0,
    this.hourlyRate,
    this.minRate,
    this.availability = Availability.available,
    this.isVerified = false,
    this.isCertified = false,
    this.badge = '',
    this.completionScore = 0,
    this.distanceKm,
    this.bio = '',
    this.experience = ExperienceLevel.beginner,
    this.responseRate = 0,
    this.portfolio = const [],
  });

  final String id;
  final String userId;
  final String name;
  final String? phone;
  final String? avatar;
  final String city;
  final String district;
  final List<String> categoryNames;
  final List<Category> categories;
  final List<Skill> skills;
  final double avgRating;
  final int totalReviews;
  final int completedMissions;
  final int? hourlyRate;
  final int? minRate;
  final Availability availability;
  final bool isVerified;
  final bool isCertified;
  final String badge;
  final int completionScore;
  final double? distanceKm;
  final String bio;
  final ExperienceLevel experience;
  final int responseRate;
  final List<PortfolioItem> portfolio;

  String get headline => categoryNames.isNotEmpty
      ? categoryNames.first
      : (categories.isNotEmpty ? categories.first.name : 'Prestataire');
  String get location => [district, city].where((s) => s.isNotEmpty).join(', ');

  factory ProviderProfile.fromJson(Map<String, dynamic> j) {
    final rawCats = (j['categories'] as List?) ?? const [];
    final cats = rawCats.whereType<Map<String, dynamic>>().map(Category.fromJson).toList();
    final names = rawCats.whereType<String>().toList();
    return ProviderProfile(
      id: _s(j['id']),
      userId: _s(j['user']),
      name: _s(j['user_name']).isEmpty ? 'Prestataire' : _s(j['user_name']),
      phone: _sOrNull(j['user_phone']),
      avatar: _sOrNull(j['avatar']),
      city: _s(j['city']),
      district: _s(j['district']),
      categoryNames: names.isNotEmpty ? names : cats.map((c) => c.name).toList(),
      categories: cats,
      skills: ((j['skills'] as List?) ?? const []).cast<Map<String, dynamic>>().map(Skill.fromJson).toList(),
      avgRating: _d(j['avg_rating']),
      totalReviews: _i(j['total_reviews']),
      completedMissions: _i(j['completed_missions']),
      hourlyRate: _iOrNull(j['hourly_rate']),
      minRate: _iOrNull(j['min_rate']),
      availability: Availability.parse(j['availability']),
      isVerified: j['is_verified'] == true,
      isCertified: j['is_certified'] == true,
      badge: _s(j['badge']),
      completionScore: _i(j['completion_score']),
      distanceKm: j['distance_km'] == null ? null : _d(j['distance_km']),
      bio: _s(j['bio']),
      experience: ExperienceLevel.parse(j['experience_level']),
      responseRate: _i(j['response_rate']),
      portfolio: ((j['portfolio'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(PortfolioItem.fromJson)
          .toList(),
    );
  }
}

// ─── Missions & candidatures ─────────────────────────────────────────────────

enum JobType {
  mission('mission', 'Mission ponctuelle'),
  fullTime('full_time', 'CDI'),
  partTime('part_time', 'Temps partiel'),
  contract('contract', 'CDD'),
  freelance('freelance', 'Freelance'),
  internship('internship', 'Stage');

  const JobType(this.api, this.label);
  final String api;
  final String label;
  static JobType parse(dynamic v) => JobType.values.firstWhere((t) => t.api == v, orElse: () => JobType.mission);
}

enum JobStatus {
  draft('draft', 'Brouillon'),
  open('open', 'Ouverte'),
  inProgress('in_progress', 'En cours'),
  completed('completed', 'Terminée'),
  cancelled('cancelled', 'Annulée'),
  disputed('disputed', 'Litige');

  const JobStatus(this.api, this.label);
  final String api;
  final String label;
  static JobStatus parse(dynamic v) => JobStatus.values.firstWhere((s) => s.api == v, orElse: () => JobStatus.open);
}

enum Urgency {
  low('Pas urgent'),
  medium('Sous 48 h'),
  high('Urgent');

  const Urgency(this.label);
  final String label;
  static Urgency parse(dynamic v) => Urgency.values.firstWhere((u) => u.name == v, orElse: () => Urgency.medium);
}

enum ApplicationStatus {
  pending('En attente'),
  accepted('Acceptée'),
  rejected('Refusée'),
  withdrawn('Retirée');

  const ApplicationStatus(this.label);
  final String label;
  static ApplicationStatus parse(dynamic v) =>
      ApplicationStatus.values.firstWhere((s) => s.name == v, orElse: () => ApplicationStatus.pending);
}

class JobApplication {
  const JobApplication({
    required this.id,
    required this.applicantId,
    required this.applicantName,
    required this.status,
    required this.createdAt,
    this.applicantPhone,
    this.proposedPrice,
    this.availableDate,
    this.coverLetter = '',
  });

  final String id;
  final String applicantId;
  final String applicantName;
  final String? applicantPhone;
  final ApplicationStatus status;
  final int? proposedPrice;
  final DateTime? availableDate;
  final String coverLetter;
  final DateTime? createdAt;

  factory JobApplication.fromJson(Map<String, dynamic> j) => JobApplication(
        id: _s(j['id']),
        applicantId: _s(j['applicant']),
        applicantName: _s(j['applicant_name']).isEmpty ? 'Candidat' : _s(j['applicant_name']),
        applicantPhone: _sOrNull(j['applicant_phone']),
        status: ApplicationStatus.parse(j['status']),
        proposedPrice: _iOrNull(j['proposed_price']),
        availableDate: _date(j['available_date']),
        coverLetter: _s(j['cover_letter']),
        createdAt: _date(j['created_at']),
      );
}

/// Mission : `JobListSerializer` (liste) ou `JobDetailSerializer` (détail).
class Job {
  const Job({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.urgency,
    required this.city,
    this.district = '',
    this.budgetMin,
    this.budgetMax,
    this.categoryName,
    this.clientName = '',
    this.applicationsCount = 0,
    this.startDate,
    this.createdAt,
    // détail
    this.description = '',
    this.address = '',
    this.agreedPrice,
    this.clientId,
    this.clientPhone,
    this.assignedToId,
    this.assignedName,
    this.applications = const [],
    this.myApplication,
    this.isDetail = false,
  });

  final String id;
  final String title;
  final JobType type;
  final JobStatus status;
  final Urgency urgency;
  final String city;
  final String district;
  final int? budgetMin;
  final int? budgetMax;
  final String? categoryName;
  final String clientName;
  final int applicationsCount;
  final DateTime? startDate;
  final DateTime? createdAt;
  final String description;
  final String address;
  final int? agreedPrice;
  final String? clientId;
  final String? clientPhone;
  final String? assignedToId;
  final String? assignedName;
  final List<JobApplication> applications;
  final JobApplication? myApplication;
  final bool isDetail;

  String get location => [district, city].where((s) => s.isNotEmpty).join(', ');

  factory Job.fromJson(Map<String, dynamic> j) {
    final cat = j['category'];
    final isDetail = j.containsKey('description');
    return Job(
      id: _s(j['id']),
      title: _s(j['title']),
      type: JobType.parse(j['job_type']),
      status: JobStatus.parse(j['status']),
      urgency: Urgency.parse(j['urgency']),
      city: _s(j['city']),
      district: _s(j['district']),
      budgetMin: _iOrNull(j['budget_min']),
      budgetMax: _iOrNull(j['budget_max']),
      categoryName: _sOrNull(j['category_name']) ?? (cat is Map ? _sOrNull(cat['name']) : null),
      clientName: _s(j['client_name']),
      applicationsCount: _i(j['applications_count']),
      startDate: _date(j['start_date']),
      createdAt: _date(j['created_at']),
      description: _s(j['description']),
      address: _s(j['address']),
      agreedPrice: _iOrNull(j['agreed_price']),
      clientId: _sOrNull(j['client']),
      clientPhone: _sOrNull(j['client_phone']),
      assignedToId: _sOrNull(j['assigned_to']),
      assignedName: _sOrNull(j['assigned_name']),
      applications: ((j['applications'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(JobApplication.fromJson)
          .toList(),
      myApplication: j['user_application'] is Map<String, dynamic>
          ? JobApplication.fromJson(j['user_application'] as Map<String, dynamic>)
          : null,
      isDetail: isDetail,
    );
  }
}

// ─── Avis ────────────────────────────────────────────────────────────────────

class Review {
  const Review({
    required this.id,
    required this.jobId,
    required this.reviewerId,
    required this.reviewerName,
    required this.revieweeId,
    required this.rating,
    this.comment = '',
    this.response = '',
    this.createdAt,
  });

  final String id;
  final String jobId;
  final String reviewerId;
  final String reviewerName;
  final String revieweeId;
  final int rating;
  final String comment;
  final String response;
  final DateTime? createdAt;

  factory Review.fromJson(Map<String, dynamic> j) => Review(
        id: _s(j['id']),
        jobId: _s(j['job']),
        reviewerId: _s(j['reviewer']),
        reviewerName: _s(j['reviewer_name']).isEmpty ? 'Utilisateur' : _s(j['reviewer_name']),
        revieweeId: _s(j['reviewee']),
        rating: _i(j['rating']),
        comment: _s(j['comment']),
        response: _s(j['response']),
        createdAt: _date(j['created_at']),
      );
}

// ─── Notifications ───────────────────────────────────────────────────────────

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    this.data = const {},
    this.createdAt,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final Map<String, dynamic> data;
  final DateTime? createdAt;

  String? get jobId => data['job_id']?.toString();

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id, type: type, title: title, body: body, data: data, createdAt: createdAt,
        isRead: isRead ?? this.isRead,
      );

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: _s(j['id']),
        type: _s(j['notif_type']),
        title: _s(j['title']),
        body: _s(j['body']),
        isRead: j['is_read'] == true,
        data: (j['data'] as Map?)?.cast<String, dynamic>() ?? const {},
        createdAt: _date(j['created_at']),
      );
}

// ─── Paiements ───────────────────────────────────────────────────────────────

class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.provider,
    required this.status,
    required this.grossAmount,
    required this.netAmount,
    required this.payerId,
    this.payeeId,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final String type;
  final String provider;
  final String status;
  final int grossAmount;
  final int netAmount;
  final String payerId;
  final String? payeeId;
  final String description;
  final DateTime? createdAt;

  static const providerLabels = {
    'orange_money': 'Orange Money',
    'wave': 'Wave',
    'moov_money': 'Moov Money',
    'cash': 'Espèces',
    'internal': 'BaaraLink',
  };
  static const statusLabels = {
    'success': 'Réussi',
    'pending': 'En attente',
    'failed': 'Échoué',
    'cancelled': 'Annulé',
    'refunded': 'Remboursé',
  };

  String get providerLabel => providerLabels[provider] ?? provider;
  String get statusLabel => statusLabels[status] ?? status;
  bool get isSuccess => status == 'success';

  /// Montant signé du point de vue de [userId] : net reçu comme bénéficiaire, sinon sortie.
  int signedFor(String userId) {
    if (type == 'withdrawal') return -grossAmount;
    return payeeId == userId ? netAmount : -grossAmount;
  }

  factory Transaction.fromJson(Map<String, dynamic> j) => Transaction(
        id: _s(j['id']),
        type: _s(j['transaction_type']),
        provider: _s(j['provider']),
        status: _s(j['status']),
        grossAmount: _i(j['gross_amount']),
        netAmount: _i(j['net_amount']),
        payerId: _s(j['payer']),
        payeeId: _sOrNull(j['payee']),
        description: _s(j['description']),
        createdAt: _date(j['created_at']),
      );
}
