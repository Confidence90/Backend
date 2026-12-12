import 'package:baaralink/core/format.dart';
import 'package:baaralink/data/models.dart';
import 'package:baaralink/data/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  group('normalizePhone (format +223 attendu par Django)', () {
    test('8 chiffres → +223', () => expect(normalizePhone('70 00 00 01'), '+22370000001'));
    test('déjà international', () => expect(normalizePhone('+22370000001'), '+22370000001'));
    test('préfixe 00', () => expect(normalizePhone('0022370000001'), '+22370000001'));
    test('223 sans +', () => expect(normalizePhone('22370000001'), '+22370000001'));
  });

  group('ProviderProfile', () {
    test('liste : catégories en noms, avg_rating en chaîne décimale', () {
      final p = ProviderProfile.fromJson({
        'id': 'p1',
        'user': 'u1',
        'user_name': 'Moussa Diarra',
        'user_phone': '+22370000002',
        'avatar': null,
        'city': 'Bamako',
        'district': 'ACI 2000',
        'categories': ['Plomberie', 'Climatisation'],
        'avg_rating': '4.50',
        'total_reviews': 12,
        'completed_missions': 30,
        'hourly_rate': 3000,
        'min_rate': null,
        'availability': 'busy',
        'is_verified': true,
        'is_certified': false,
        'badge': '',
        'completion_score': 70,
        'distance_km': null,
      });
      expect(p.avgRating, 4.5);
      expect(p.headline, 'Plomberie');
      expect(p.location, 'ACI 2000, Bamako');
      expect(p.availability, Availability.busy);
      expect(p.phone, '+22370000002');
    });

    test('détail : catégories en objets, compétences et portfolio', () {
      final p = ProviderProfile.fromJson({
        'id': 'p1',
        'user': 'u1',
        'user_name': 'Fanta Keita',
        'categories': [
          {'id': 'c1', 'name': 'Couture', 'skills': [{'id': 's1', 'name': 'Bazin'}]},
        ],
        'skills': [{'id': 's1', 'name': 'Bazin', 'slug': 'bazin'}],
        'experience_level': 'expert',
        'avg_rating': '0.00',
        'portfolio': [
          {'id': 'i1', 'image': 'http://x/a.png', 'title': 'Robe', 'description': '', 'created_at': '2026-01-01T00:00:00Z'},
        ],
      });
      expect(p.categories.single.name, 'Couture');
      expect(p.categoryNames, ['Couture']);
      expect(p.skills.single.id, 's1');
      expect(p.experience, ExperienceLevel.expert);
      expect(p.portfolio.single.title, 'Robe');
      expect(p.avgRating, 0);
    });
  });

  group('Job', () {
    test('liste (JobListSerializer)', () {
      final j = Job.fromJson({
        'id': 'j1',
        'title': 'Fuite cuisine',
        'job_type': 'full_time',
        'status': 'in_progress',
        'urgency': 'high',
        'city': 'Bamako',
        'district': '',
        'budget_min': 10000,
        'budget_max': 20000,
        'category_name': 'Plomberie',
        'client_name': 'Awa D',
        'applications_count': 3,
        'created_at': '2026-12-01T10:00:00Z',
      });
      expect(j.type, JobType.fullTime);
      expect(j.status, JobStatus.inProgress);
      expect(j.urgency, Urgency.high);
      expect(j.isDetail, isFalse);
      expect(j.location, 'Bamako');
    });

    test('détail (JobDetailSerializer) avec candidatures', () {
      final j = Job.fromJson({
        'id': 'j1',
        'title': 'Fuite',
        'description': 'Robinet',
        'job_type': 'mission',
        'status': 'open',
        'urgency': 'low',
        'city': 'Bamako',
        'category': {'id': 'c1', 'name': 'Plomberie', 'slug': 'p', 'icon': ''},
        'client': 'u1',
        'client_name': 'Awa D',
        'assigned_to': null,
        'applications': [
          {'id': 'a1', 'applicant': 'u2', 'applicant_name': 'Moussa', 'status': 'pending', 'proposed_price': 15000, 'available_date': '2026-12-20', 'cover_letter': 'Dispo', 'created_at': '2026-12-02T08:00:00Z'},
        ],
        'user_application': null,
      });
      expect(j.isDetail, isTrue);
      expect(j.categoryName, 'Plomberie');
      expect(j.clientId, 'u1');
      expect(j.applications.single.proposedPrice, 15000);
      expect(j.applications.single.status, ApplicationStatus.pending);
      expect(j.myApplication, isNull);
    });
  });

  test('Paginated accepte une liste brute ou une page DRF', () {
    final page = Paginated.fromJson({'count': 1, 'next': 'http://x?page=2', 'results': [{'id': 'r1'}]}, (m) => m['id']);
    expect(page.count, 1);
    expect(page.hasMore, isTrue);
    final raw = Paginated.fromJson([{'id': 'a'}, {'id': 'b'}], (m) => m['id']);
    expect(raw.results, ['a', 'b']);
  });

  test('Transaction.signedFor : net reçu, brut payé, retrait négatif', () {
    Transaction tx(String type, String payer, String? payee) => Transaction.fromJson({
          'id': 't',
          'transaction_type': type,
          'provider': 'orange_money',
          'status': 'success',
          'gross_amount': 10000,
          'net_amount': 9250,
          'payer': payer,
          'payee': payee,
        });
    expect(tx('payment', 'client', 'pro').signedFor('pro'), 9250);
    expect(tx('payment', 'client', 'pro').signedFor('client'), -10000);
    expect(tx('withdrawal', 'pro', null).signedFor('pro'), -10000);
    expect(tx('payment', 'client', 'pro').providerLabel, 'Orange Money');
  });

  test('UserRole est envoyé et lu en minuscules', () {
    expect(UserRole.provider.name, 'provider');
    expect(UserRole.parse('PROVIDER'), UserRole.provider);
    expect(UserRole.parse(null), UserRole.client);
  });

  group('format', () {
    test('fcfa', () => expect(fcfa(85000).replaceAll(' ', ' ').replaceAll(' ', ' '), '85 000 FCFA'));
    test('budget', () {
      expect(budget(null, null), 'À négocier');
      expect(budget(5000, 5000).replaceAll(RegExp(r'\s'), ' '), '5 000 FCFA');
    });
    test('initials', () {
      expect(initials('Aïssata Traoré'), 'AT');
      expect(initials('Moussa'), 'M');
      expect(initials('  '), '?');
    });
    test('formatPhone', () {
      expect(formatPhone('+22370000001'), '+223 70 00 00 01');
      expect(formatPhone('+33612345678'), '+33612345678');
    });
    test('fcfa sans espace fine (absente de la police Fraunces)', () => expect(fcfa(85000).contains('\u202f'), isFalse));
    test('timeAgo', () {
      expect(timeAgo(DateTime.now().subtract(const Duration(minutes: 5))), 'Il y a 5 min');
      expect(timeAgo(DateTime.now().subtract(const Duration(hours: 30))), 'Hier');
    });
  });
}
