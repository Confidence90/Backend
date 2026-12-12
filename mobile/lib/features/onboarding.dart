// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.night,
      body: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: BogolanPainter(color: Colors.white, opacity: 0.06))),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BaaraLogo(size: 76),
            const SizedBox(height: 22),
            Text('BaaraLink', style: display(context, size: 34, color: Colors.white)),
            const SizedBox(height: 6),
            Text('Le bon talent, au bon endroit.',
                style: context.t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.7))),
            const SizedBox(height: 36),
            SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: c.primary)),
          ]),
        ),
      ]),
    );
  }
}

class _Slide {
  const _Slide(this.icon, this.kicker, this.title, this.body, this.badges);
  final IconData icon;
  final String kicker;
  final String title;
  final String body;
  final List<(IconData, String)> badges;
}

const _slides = [
  _Slide(
    Icons.handyman_rounded,
    'Trouvez',
    'Des artisans de confiance, près de chez vous',
    'Plombiers, électriciens, couturières, maçons… comparez les profils vérifiés et leurs avis.',
    [(Icons.verified_rounded, 'Profils vérifiés'), (Icons.star_rounded, 'Avis réels')],
  ),
  _Slide(
    Icons.campaign_rounded,
    'Publiez',
    'Décrivez votre besoin, recevez des propositions',
    'Publiez une mission en une minute. Les prestataires postulent avec leur prix et leurs disponibilités.',
    [(Icons.bolt_rounded, 'Réponses rapides'), (Icons.payments_rounded, 'Prix transparents')],
  ),
  _Slide(
    Icons.trending_up_rounded,
    'Développez',
    'Vous êtes prestataire ? Faites grandir votre activité',
    'Trouvez de nouvelles missions, montrez vos réalisations et bâtissez votre réputation.',
    [(Icons.photo_library_rounded, 'Portfolio'), (Icons.account_balance_wallet_rounded, 'Mobile Money')],
  ),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _finish() => ref.read(onboardingSeenProvider.notifier).markSeen();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final last = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.sm, 0),
            child: Row(children: [
              const BaaraLogo(size: 34, withWordmark: true),
              const Spacer(),
              AnimatedOpacity(
                opacity: last ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: TextButton(onPressed: last ? null : _finish, child: Text('Passer', style: TextStyle(color: c.muted))),
              ),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => _SlideView(slide: _slides[i], index: i),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.lg),
            child: Row(children: [
              Row(
                children: List.generate(_slides.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.only(right: 6),
                    height: 8,
                    width: active ? 28 : 8,
                    decoration: BoxDecoration(
                      color: active ? c.primary : c.border,
                      borderRadius: BorderRadius.circular(R.pill),
                    ),
                  );
                }),
              ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: Size(last ? 160 : 58, 58), padding: EdgeInsets.zero),
                onPressed: last
                    ? _finish
                    : () => _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: last
                      ? const Padding(
                          key: ValueKey('go'),
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: Text('Commencer'),
                        )
                      : const Icon(Icons.arrow_forward_rounded, key: ValueKey('next')),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide, required this.index});
  final _Slide slide;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.page),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: Gap.lg),
        Expanded(
          child: NightCard(
            padding: EdgeInsets.zero,
            child: Stack(children: [
              Center(
                child: Container(
                  width: 148,
                  height: 148,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                  ),
                  child: Center(
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [c.primary, c.primaryDeep]),
                        boxShadow: [BoxShadow(color: c.primary.withValues(alpha: 0.5), blurRadius: 40)],
                      ),
                      child: Icon(slide.icon, size: 46, color: Colors.white),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                bottom: 18,
                right: 18,
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final (icon, label) in slide.badges)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(R.pill),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(icon, size: 15, color: c.gold),
                        const SizedBox(width: 6),
                        Text(label,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: Gap.xl),
        Text('0${index + 1} — ${slide.kicker}'.toUpperCase(),
            style: context.t.labelMedium?.copyWith(color: c.primary, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(slide.title, style: display(context, size: 30)),
        const SizedBox(height: 12),
        Text(slide.body, style: context.t.bodyLarge?.copyWith(color: c.muted)),
        const SizedBox(height: Gap.xl),
      ]),
    );
  }
}
