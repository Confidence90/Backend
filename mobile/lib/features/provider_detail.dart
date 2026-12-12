import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/router.dart';
import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ProviderDetailScreen extends ConsumerWidget {
  const ProviderDetailScreen({super.key, required this.profileId, this.phone});
  final String profileId;

  /// Le détail Django n'expose pas le téléphone : transmis depuis la liste si connu.
  final String? phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(profileDetailProvider(profileId));
    return Scaffold(
      body: AsyncView(
        value: res,
        onRetry: () => ref.invalidate(profileDetailProvider(profileId)),
        loading: const Center(child: CircularProgressIndicator()),
        data: (p) => _Body(p: p, phone: phone),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.p, this.phone});
  final ProviderProfile p;
  final String? phone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final me = ref.watch(currentUserProvider);
    final isMe = me?.id == p.userId;
    final reviews = ref.watch(reviewsForUserProvider(p.userId));
    final top = MediaQuery.paddingOf(context).top;

    return Stack(children: [
      CustomScrollView(slivers: [
        // ── En-tête immersif
        SliverToBoxAdapter(
          child: NightCard(
            radius: 0,
            padding: EdgeInsets.fromLTRB(Gap.page, top + 56, Gap.page, 26),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [c.primary, c.gold]),
                ),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.night),
                  child: AppAvatar(name: p.name, url: p.avatar, size: 96),
                ),
              ),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(p.name, style: display(context, size: 26, color: Colors.white), textAlign: TextAlign.center)),
                if (p.isVerified) ...[const SizedBox(width: 6), Icon(Icons.verified_rounded, color: c.info, size: 22)],
              ]),
              const SizedBox(height: 4),
              Text(
                [p.headline, if (p.location.isNotEmpty) p.location].join(' · '),
                style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                _HeaderTag(
                  icon: Icons.circle,
                  iconColor: p.availability == Availability.available ? c.success : c.warning,
                  label: p.availability.label,
                ),
                _HeaderTag(icon: Icons.school_outlined, label: '${p.experience.label} · ${p.experience.range}'),
                if (p.isCertified) _HeaderTag(icon: Icons.workspace_premium_rounded, iconColor: c.gold, label: 'Certifié'),
              ]),
            ]),
          ),
        ),
        // ── Statistiques
        SliverToBoxAdapter(
          child: Transform.translate(
            offset: const Offset(0, -1),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
              child: Tile(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: IntrinsicHeight(
                  child: Row(children: [
                    _Stat(value: p.avgRating > 0 ? p.avgRating.toStringAsFixed(1) : '—', label: 'Note', icon: Icons.star_rounded, color: c.gold),
                    VerticalDivider(color: c.border),
                    _Stat(value: '${p.totalReviews}', label: 'Avis'),
                    VerticalDivider(color: c.border),
                    _Stat(value: '${p.completedMissions}', label: 'Missions'),
                    VerticalDivider(color: c.border),
                    _Stat(value: '${p.responseRate}%', label: 'Réponse'),
                  ]),
                ),
              ),
            ),
          ),
        ),
        // ── Tarifs
        if (p.hourlyRate != null || p.minRate != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
              child: Row(children: [
                if (p.hourlyRate != null)
                  Expanded(child: _PriceBox(label: 'Tarif horaire', value: fcfa(p.hourlyRate), icon: Icons.schedule_rounded)),
                if (p.hourlyRate != null && p.minRate != null) const SizedBox(width: 12),
                if (p.minRate != null)
                  Expanded(child: _PriceBox(label: 'Prestation min.', value: fcfa(p.minRate), icon: Icons.payments_outlined)),
              ]),
            ),
          ),
        // ── À propos
        if (p.bio.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SectionHeader('À propos')),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: Text(p.bio, style: context.t.bodyLarge?.copyWith(color: c.ink.withValues(alpha: 0.85))),
            ),
          ),
        ],
        // ── Compétences
        if (p.skills.isNotEmpty || p.categories.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SectionHeader('Savoir-faire')),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final cat in p.categories) Tag(cat.name, tone: Tone.primary, icon: categoryIcon(cat.name)),
                for (final s in p.skills) Tag(s.name),
              ]),
            ),
          ),
        ],
        // ── Portfolio
        if (p.portfolio.isNotEmpty) ...[
          SliverToBoxAdapter(child: SectionHeader('Réalisations', subtitle: '${p.portfolio.length} photo${p.portfolio.length > 1 ? 's' : ''}')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Gap.page),
                itemCount: p.portfolio.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _PortfolioThumb(item: p.portfolio[i], all: p.portfolio, index: i),
              ),
            ),
          ),
        ],
        // ── Avis
        SliverToBoxAdapter(child: SectionHeader('Avis clients', subtitle: p.totalReviews > 0 ? '${p.totalReviews} avis' : null)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 120),
          sliver: SliverToBoxAdapter(
            child: reviews.when(
              data: (list) => list.isEmpty
                  ? Text('Pas encore d\'avis pour ce prestataire.', style: context.t.bodyMedium?.copyWith(color: c.muted))
                  : Column(children: [for (final r in list.take(5)) ReviewTile(review: r)]),
              loading: () => const SkeletonList(count: 2, itemHeight: 80),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
        ),
      ]),
      // ── Barre supérieure flottante
      Positioned(
        top: top + 6,
        left: 12,
        child: IconButton(
          onPressed: () => context.pop(),
          style: IconButton.styleFrom(backgroundColor: Colors.black.withValues(alpha: 0.35)),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
      ),
      // ── Actions
      if (!isMe)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(Gap.page, 12, Gap.page, 12 + MediaQuery.paddingOf(context).bottom),
            decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
            child: Row(children: [
              if (phone != null) ...[
                IconButton.outlined(
                  tooltip: 'Appeler',
                  onPressed: () => launchUrl(Uri.parse('tel:$phone')),
                  style: IconButton.styleFrom(fixedSize: const Size(54, 54), side: BorderSide(color: c.border, width: 1.4)),
                  icon: const Icon(Icons.call_outlined),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'WhatsApp',
                  onPressed: () => launchUrl(
                    Uri.parse('https://wa.me/${phone!.replaceAll('+', '')}'),
                    mode: LaunchMode.externalApplication,
                  ),
                  style: IconButton.styleFrom(fixedSize: const Size(54, 54), side: BorderSide(color: c.border, width: 1.4)),
                  icon: Icon(Icons.chat_outlined, color: c.success),
                ),
                const SizedBox(width: 10),
              ],
              if (me != null && !me.isProvider)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(Routes.postJob),
                    icon: const Icon(Icons.add_task_rounded),
                    label: const Text('Proposer une mission'),
                  ),
                ),
            ]),
          ),
        ),
    ]);
  }
}

class _HeaderTag extends StatelessWidget {
  const _HeaderTag({required this.icon, required this.label, this.iconColor});
  final IconData icon;
  final String label;
  final Color? iconColor;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(R.pill),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: icon == Icons.circle ? 8 : 14, color: iconColor ?? Colors.white70),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.icon, this.color});
  final String value;
  final String label;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[Icon(icon, size: 18, color: color), const SizedBox(width: 3)],
            Text(value, style: display(context, size: 20)),
          ]),
          const SizedBox(height: 2),
          Text(label, style: context.t.bodySmall),
        ]),
      );
}

class _PriceBox extends StatelessWidget {
  const _PriceBox({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Tile(
        child: Row(children: [
          IconBubble(icon, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: context.t.bodySmall),
              Text(value, style: context.t.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      );
}

class _PortfolioThumb extends StatelessWidget {
  const _PortfolioThumb({required this.item, required this.all, required this.index});
  final PortfolioItem item;
  final List<PortfolioItem> all;
  final int index;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => showDialog(
          context: context,
          barrierColor: Colors.black87,
          builder: (_) => _Gallery(items: all, initial: index),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(R.md),
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: CachedNetworkImage(
              imageUrl: item.image,
              fit: BoxFit.cover,
              placeholder: (_, __) => const Skeleton(height: 150, radius: 0),
              errorWidget: (_, __, ___) => Container(color: context.c.surfaceAlt, child: const Icon(Icons.broken_image_outlined)),
            ),
          ),
        ),
      );
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.items, required this.initial});
  final List<PortfolioItem> items;
  final int initial;
  @override
  Widget build(BuildContext context) => Stack(children: [
        PageView.builder(
          controller: PageController(initialPage: initial),
          itemCount: items.length,
          itemBuilder: (_, i) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            InteractiveViewer(child: CachedNetworkImage(imageUrl: items[i].image, fit: BoxFit.contain)),
            if (items[i].title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(items[i].title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          right: 12,
          child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
        ),
      ]);
}

/// Avis (réutilisé sur le profil et « Mes avis »).
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});
  final Review review;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Tile(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AppAvatar(name: review.reviewerName, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(review.reviewerName, style: context.t.titleSmall),
                Text(timeAgo(review.createdAt), style: context.t.bodySmall),
              ]),
            ),
            StarRow(value: review.rating, size: 15),
          ]),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(review.comment, style: context.t.bodyMedium),
          ],
          if (review.response.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(R.sm)),
              child: Text('Réponse : ${review.response}', style: context.t.bodySmall?.copyWith(color: c.ink)),
            ),
          ],
        ]),
      ),
    );
  }
}
