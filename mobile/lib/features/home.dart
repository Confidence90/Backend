// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/router.dart';
import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'explore.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    return user.isProvider ? const _ProviderHome() : const _ClientHome();
  }
}

/// En-tête : salutation, cloche de notifications, avatar.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider)!;
    final unread = ref.watch(unreadCountProvider);
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page - 6, Gap.md),
      child: Row(children: [
        GestureDetector(
          onTap: () => context.go(Routes.me),
          child: AppAvatar(name: user.fullName, size: 46),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${greeting()},', style: context.t.bodySmall),
            Text(user.firstName.isEmpty ? 'Bienvenue' : user.firstName,
                style: display(context, size: 22), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: () => context.push(Routes.notifications),
          style: IconButton.styleFrom(
            backgroundColor: c.surface,
            side: BorderSide(color: c.border),
            fixedSize: const Size(46, 46),
          ),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 9 ? '9+' : '$unread'),
            backgroundColor: c.primary,
            child: Icon(Icons.notifications_none_rounded, color: c.ink),
          ),
        ),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Accueil client
// ═════════════════════════════════════════════════════════════════════════════

class _ClientHome extends ConsumerWidget {
  const _ClientHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final cats = ref.watch(categoriesProvider);
    final top = ref.watch(topProvidersProvider);
    final myJobs = ref.watch(myJobsProvider);

    Future<void> refresh() async {
      ref.invalidate(topProvidersProvider);
      ref.invalidate(myJobsProvider);
      ref.invalidate(notificationsProvider);
      await ref.read(myJobsProvider.future);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(padding: const EdgeInsets.only(bottom: Gap.xl), children: [
            const HomeHeader(),
            // ── Héros : recherche + publication
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: NightCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("De quoi avez-vous\nbesoin aujourd'hui ?", style: display(context, size: 26, color: Colors.white)),
                  const SizedBox(height: 18),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(R.md),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(R.md),
                      onTap: () => context.go(Routes.explore),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        child: Row(children: [
                          Icon(Icons.search_rounded, color: BaaraColors.light.muted),
                          const SizedBox(width: 10),
                          Text('Plombier, couturière, électricien…',
                              style: context.t.bodyMedium?.copyWith(color: BaaraColors.light.muted)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () => context.push(Routes.postJob),
                    style: TextButton.styleFrom(foregroundColor: Colors.white, padding: EdgeInsets.zero),
                    icon: Icon(Icons.add_circle_rounded, color: c.gold),
                    label: const Text('Ou publiez une mission en 1 minute'),
                  ),
                ]),
              ),
            ),
            // ── Catégories
            const SectionHeader('Catégories'),
            SizedBox(
              height: 104,
              child: cats.when(
                skipLoadingOnRefresh: true,
                data: (list) => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) => _CategoryBubble(
                    cat: list[i],
                    onTap: () {
                      ref.read(exploreCategoryProvider.notifier).state = list[i].id;
                      context.go(Routes.explore);
                    },
                  ),
                ),
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  itemCount: 5,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, __) => const Skeleton(width: 78, height: 96, radius: R.md),
                ),
                error: (_, __) => Center(
                  child: TextButton(onPressed: () => ref.invalidate(categoriesProvider), child: const Text('Réessayer')),
                ),
              ),
            ),
            // ── Meilleurs prestataires
            SectionHeader('Les mieux notés', action: 'Tout voir', onAction: () => context.go(Routes.explore)),
            SizedBox(
              height: 172,
              child: top.when(
                skipLoadingOnRefresh: true,
                data: (list) => list.isEmpty
                    ? Center(child: Text('Aucun prestataire pour le moment.', style: context.t.bodySmall))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) =>
                            ProviderCard(p: list[i], onTap: () => context.push(Routes.provider(list[i].id), extra: list[i].phone)),
                      ),
                loading: () => ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => const Skeleton(width: 172, height: 172, radius: R.md),
                ),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(topProvidersProvider)),
              ),
            ),
            // ── Missions en cours
            SectionHeader('Vos missions', action: 'Gérer', onAction: () => context.go(Routes.jobs)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: myJobs.when(
                skipLoadingOnRefresh: true,
                data: (jobs) {
                  final active = jobs.where((j) => j.status == JobStatus.open || j.status == JobStatus.inProgress).take(3).toList();
                  if (active.isEmpty) {
                    return Tile(
                      onTap: () => context.push(Routes.postJob),
                      child: Row(children: [
                        const IconBubble(Icons.add_rounded),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Aucune mission en cours', style: context.t.titleSmall),
                            Text('Publiez votre besoin et recevez des propositions.', style: context.t.bodySmall),
                          ]),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.muted),
                      ]),
                    );
                  }
                  return Column(children: [
                    for (final j in active)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: JobCard(job: j, showStatus: true, onTap: () => context.push(Routes.job(j.id))),
                      ),
                  ]);
                },
                loading: () => const SkeletonList(count: 2),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(myJobsProvider)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _CategoryBubble extends StatelessWidget {
  const _CategoryBubble({required this.cat, required this.onTap});
  final Category cat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 80,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R.md),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(R.md + 2),
              border: Border.all(color: c.border),
            ),
            child: Icon(categoryIcon(cat.name), color: c.primary, size: 28),
          ),
          const SizedBox(height: 8),
          Text(cat.name,
              style: context.t.labelMedium?.copyWith(color: c.ink, fontSize: 12),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Accueil prestataire
// ═════════════════════════════════════════════════════════════════════════════

class _ProviderHome extends ConsumerWidget {
  const _ProviderHome();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final user = ref.watch(currentUserProvider)!;
    final profile = ref.watch(myProfileProvider);
    final assigned = ref.watch(assignedJobsProvider);
    final txs = ref.watch(transactionsProvider);
    final feed = ref.watch(openJobsProvider((search: '', categoryId: null)));

    final now = DateTime.now();
    final monthIncome = (txs.valueOrNull ?? const <Transaction>[])
        .where((t) => t.isSuccess && t.payeeId == user.id && t.createdAt != null &&
            t.createdAt!.year == now.year && t.createdAt!.month == now.month)
        .fold<int>(0, (s, t) => s + t.netAmount);

    Future<void> refresh() async {
      ref.invalidate(myProfileProvider);
      ref.invalidate(assignedJobsProvider);
      ref.invalidate(transactionsProvider);
      ref.invalidate(openJobsProvider);
      ref.invalidate(notificationsProvider);
      await ref.read(assignedJobsProvider.future);
    }

    final p = profile.valueOrNull;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(padding: const EdgeInsets.only(bottom: Gap.xl), children: [
            const HomeHeader(),
            // ── Héros : revenus & réputation
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: NightCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('Revenus du mois', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                    const Spacer(),
                    _AvailabilitySwitch(profile: p),
                  ]),
                  const SizedBox(height: 6),
                  Text(txs.hasValue ? fcfa(monthIncome) : '— FCFA', style: display(context, size: 34, color: Colors.white)),
                  const SizedBox(height: 18),
                  Row(children: [
                    _HeroStat(icon: Icons.star_rounded, iconColor: c.gold,
                        value: p == null || p.avgRating == 0 ? '—' : p.avgRating.toStringAsFixed(1), label: '${p?.totalReviews ?? 0} avis'),
                    _HeroStat(icon: Icons.task_alt_rounded, iconColor: c.success, value: '${p?.completedMissions ?? 0}', label: 'terminées'),
                    _HeroStat(icon: Icons.bolt_rounded, iconColor: c.primary,
                        value: '${(assigned.valueOrNull ?? const []).where((j) => j.status == JobStatus.inProgress).length}', label: 'en cours'),
                  ]),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => context.push(Routes.wallet),
                    child: Row(children: [
                      Icon(Icons.account_balance_wallet_outlined, size: 18, color: c.gold),
                      const SizedBox(width: 8),
                      const Text('Voir mon portefeuille', style: TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_rounded, size: 18, color: Colors.white),
                    ]),
                  ),
                ]),
              ),
            ),
            // ── Profil à compléter
            if (p != null && p.completionScore < 80)
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
                child: Tile(
                  onTap: () => context.push(Routes.editProfile),
                  color: c.primarySoft,
                  child: Row(children: [
                    SizedBox.square(
                      dimension: 48,
                      child: Stack(alignment: Alignment.center, children: [
                        CircularProgressIndicator(
                          value: p.completionScore / 100,
                          strokeWidth: 4.5,
                          backgroundColor: c.surface,
                          strokeCap: StrokeCap.round,
                        ),
                        Text('${p.completionScore}%', style: context.t.labelMedium?.copyWith(color: c.ink, fontWeight: FontWeight.w800, fontSize: 11)),
                      ]),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Complétez votre profil', style: context.t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                        Text('Un profil complet apparaît plus haut dans les recherches.', style: context.t.bodySmall),
                      ]),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.primary),
                  ]),
                ),
              ),
            // ── Missions en cours
            SectionHeader('Missions en cours', action: 'Toutes', onAction: () => context.go(Routes.jobs)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: assigned.when(
                skipLoadingOnRefresh: true,
                data: (jobs) {
                  final active = jobs.where((j) => j.status == JobStatus.inProgress).take(3).toList();
                  if (active.isEmpty) {
                    return Tile(
                      child: Row(children: [
                        IconBubble(Icons.work_outline_rounded, color: c.info),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text('Aucune mission en cours. Postulez aux offres ci-dessous !', style: context.t.bodyMedium),
                        ),
                      ]),
                    );
                  }
                  return Column(children: [
                    for (final j in active)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: JobCard(job: j, showStatus: true, onTap: () => context.push(Routes.job(j.id))),
                      ),
                  ]);
                },
                loading: () => const SkeletonList(count: 1),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(assignedJobsProvider)),
              ),
            ),
            // ── Nouvelles offres
            SectionHeader('Nouvelles offres', subtitle: 'Postulez avant les autres', action: 'Explorer', onAction: () => context.go(Routes.explore)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: feed.when(
                skipLoadingOnRefresh: true,
                data: (page) => page.results.isEmpty
                    ? const EmptyState(icon: Icons.inbox_outlined, title: 'Pas de nouvelle offre', message: 'Revenez un peu plus tard.')
                    : Column(children: [
                        for (final j in page.results.take(5))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: JobCard(job: j, onTap: () => context.push(Routes.job(j.id))),
                          ),
                      ]),
                loading: () => const SkeletonList(count: 3),
                error: (e, _) => ErrorState(error: e, onRetry: () => ref.invalidate(openJobsProvider)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.icon, required this.iconColor, required this.value, required this.label});
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(R.sm),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 4),
              Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ]),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11.5)),
          ]),
        ),
      );
}

/// Bascule de disponibilité (PATCH /profiles/me/ availability).
class _AvailabilitySwitch extends ConsumerStatefulWidget {
  const _AvailabilitySwitch({required this.profile});
  final ProviderProfile? profile;
  @override
  ConsumerState<_AvailabilitySwitch> createState() => _AvailabilitySwitchState();
}

class _AvailabilitySwitchState extends ConsumerState<_AvailabilitySwitch> {
  bool _busy = false;

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      await ref.read(profilesRepoProvider).updateMe({'availability': on ? 'available' : 'busy'});
      ref.invalidate(myProfileProvider);
      await ref.read(myProfileProvider.future);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = widget.profile?.availability == Availability.available;
    return GestureDetector(
      onTap: widget.profile == null || _busy ? null : () => _toggle(!on),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
        decoration: BoxDecoration(
          color: on ? c.success.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(R.pill),
          border: Border.all(color: on ? c.success.withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.2)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _busy
              ? const SizedBox.square(dimension: 10, child: CircularProgressIndicator(strokeWidth: 1.6, color: Colors.white))
              : Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: on ? c.success : Colors.white54)),
          const SizedBox(width: 7),
          Text(on ? 'Disponible' : 'Occupé', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
      ),
    );
  }
}
