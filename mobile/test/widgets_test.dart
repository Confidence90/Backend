import 'package:baaralink/data/models.dart';
import 'package:baaralink/ui/theme.dart';
import 'package:baaralink/ui/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Thème minimal (sans google_fonts, qui chargerait les polices depuis le réseau).
Widget wrap(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
      theme: ThemeData(
        brightness: b,
        extensions: [b == Brightness.light ? BaaraColors.light : BaaraColors.dark],
      ),
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    );

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  const job = Job(
    id: 'j1',
    title: 'Réparer une fuite sous l’évier',
    type: JobType.mission,
    status: JobStatus.open,
    urgency: Urgency.high,
    city: 'Bamako',
    district: 'Hamdallaye',
    budgetMin: 10000,
    budgetMax: 25000,
    categoryName: 'Plomberie',
    applicationsCount: 2,
  );

  testWidgets('JobCard affiche titre, lieu, budget et badge urgent', (tester) async {
    var tapped = false;
    await tester.pumpWidget(wrap(JobCard(job: job, onTap: () => tapped = true)));
    expect(find.text('Réparer une fuite sous l’évier'), findsOneWidget);
    expect(find.text('Hamdallaye, Bamako'), findsOneWidget);
    expect(find.text('Urgent'), findsOneWidget);
    expect(find.text('2 en attente'), findsOneWidget);
    expect(find.textContaining('FCFA'), findsOneWidget);
    await tester.tap(find.byType(JobCard));
    expect(tapped, isTrue);
  });

  testWidgets('JobCard en mode statut affiche le statut à la place de « Urgent »', (tester) async {
    await tester.pumpWidget(wrap(const JobCard(job: job, showStatus: true)));
    expect(find.text('Ouverte'), findsOneWidget);
    expect(find.text('Urgent'), findsNothing);
  });

  testWidgets('ProviderTile : note, avis, tarif et badge vérifié (thème sombre)', (tester) async {
    final p = ProviderProfile.fromJson({
      'id': 'p1',
      'user': 'u1',
      'user_name': 'Moussa Diarra',
      'categories': ['Plomberie'],
      'avg_rating': '4.80',
      'total_reviews': 24,
      'hourly_rate': 3500,
      'city': 'Bamako',
      'is_verified': true,
      'is_certified': true,
    });
    await tester.pumpWidget(wrap(ProviderTile(p: p), b: Brightness.dark));
    expect(find.text('Moussa Diarra'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text(' (24)'), findsOneWidget);
    expect(find.text('FCFA/h'), findsOneWidget);
    expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
  });

  testWidgets('RatingPill affiche « Nouveau » sans note', (tester) async {
    await tester.pumpWidget(wrap(const RatingPill(rating: 0)));
    expect(find.text('Nouveau'), findsOneWidget);
  });

  testWidgets('EmptyState déclenche son action', (tester) async {
    var hit = false;
    await tester.pumpWidget(wrap(EmptyState(
      icon: Icons.inbox_outlined,
      title: 'Vide',
      message: 'Rien ici',
      action: 'Publier',
      onAction: () => hit = true,
    )));
    await tester.tap(find.text('Publier'));
    expect(hit, isTrue);
  });

  testWidgets('categoryIcon associe les métiers courants', (tester) async {
    expect(categoryIcon('Plomberie & sanitaire'), Icons.plumbing_rounded);
    expect(categoryIcon('Électricité bâtiment'), Icons.electrical_services_rounded);
    expect(categoryIcon('Inconnu'), Icons.handyman_rounded);
  });
}
