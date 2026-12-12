import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api/api_exception.dart';
import '../core/format.dart';
import '../data/models.dart';
import 'theme.dart';

// ═════════════════════════════════════════════════════════════════════════════
// Motif bogolan — signature visuelle (lignes géométriques sahéliennes)
// ═════════════════════════════════════════════════════════════════════════════

class BogolanPainter extends CustomPainter {
  BogolanPainter({required this.color, this.opacity = 0.12});
  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const cell = 34.0;
    for (double y = -cell; y < size.height + cell; y += cell) {
      final row = (y / cell).round();
      for (double x = -cell; x < size.width + cell; x += cell) {
        final col = (x / cell).round();
        final o = Offset(x, y);
        switch ((row + col) % 4) {
          case 0: // chevron
            canvas.drawPath(
              Path()
                ..moveTo(o.dx + 6, o.dy + 22)
                ..lineTo(o.dx + 17, o.dy + 11)
                ..lineTo(o.dx + 28, o.dy + 22),
              p,
            );
          case 1: // points
            final dot = Paint()..color = color.withValues(alpha: opacity * 1.2);
            for (var i = 0; i < 3; i++) {
              canvas.drawCircle(o + Offset(9.0 + i * 8, 17), 1.6, dot);
            }
          case 2: // losange
            canvas.drawPath(
              Path()
                ..moveTo(o.dx + 17, o.dy + 7)
                ..lineTo(o.dx + 27, o.dy + 17)
                ..lineTo(o.dx + 17, o.dy + 27)
                ..lineTo(o.dx + 7, o.dy + 17)
                ..close(),
              p,
            );
          default: // traits parallèles
            canvas.drawLine(o + const Offset(8, 12), o + const Offset(26, 12), p);
            canvas.drawLine(o + const Offset(8, 22), o + const Offset(26, 22), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(BogolanPainter old) => old.color != color || old.opacity != opacity;
}

/// Carte « nuit » avec dégradé, halo terracotta et motif bogolan.
class NightCard extends StatelessWidget {
  const NightCard({super.key, required this.child, this.padding = const EdgeInsets.all(22), this.radius = R.lg});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.night, c.nightSoft],
          ),
        ),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: BogolanPainter(color: Colors.white, opacity: 0.07))),
          Positioned(
            right: -60,
            top: -70,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [c.primary.withValues(alpha: 0.55), c.primary.withValues(alpha: 0)]),
              ),
            ),
          ),
          Padding(padding: padding, child: DefaultTextStyle.merge(style: const TextStyle(color: Colors.white), child: child)),
        ]),
      ),
    );
  }
}

/// Logo BaaraLink : deux maillons entrelacés.
class BaaraLogo extends StatelessWidget {
  const BaaraLogo({super.key, this.size = 44, this.withWordmark = false, this.light = false});
  final double size;
  final bool withWordmark;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c.primary, c.primaryDeep]),
        boxShadow: [BoxShadow(color: c.primary.withValues(alpha: 0.35), blurRadius: size * 0.4, offset: Offset(0, size * 0.12))],
      ),
      child: CustomPaint(painter: _LinkMarkPainter()),
    );
    if (!withWordmark) return mark;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      mark,
      SizedBox(width: size * 0.28),
      Text.rich(
        TextSpan(children: [
          TextSpan(text: 'Baara', style: display(context, size: size * 0.55, color: light ? Colors.white : c.ink)),
          TextSpan(
            text: 'Link',
            style: display(context, size: size * 0.55, color: light ? Colors.white : c.primary, weight: FontWeight.w400)
                .copyWith(fontStyle: FontStyle.italic),
          ),
        ]),
      ),
    ]);
  }
}

class _LinkMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * 0.085
      ..strokeCap = StrokeCap.round;
    final w = s.width * 0.34, h = s.width * 0.2, r = Radius.circular(h / 2);
    canvas.save();
    canvas.translate(s.width / 2, s.height / 2);
    canvas.rotate(-math.pi / 4);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(-w * 0.32, 0), width: w, height: h), r), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w * 0.32, 0), width: w, height: h), r), p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═════════════════════════════════════════════════════════════════════════════
// Avatars, notes, statuts
// ═════════════════════════════════════════════════════════════════════════════

const _avatarHues = [Color(0xFFE2622B), Color(0xFF2F6CAD), Color(0xFF2E8B57), Color(0xFF8E4FB5), Color(0xFFC0820E), Color(0xFFB8336A)];

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.url, this.size = 48, this.verified = false});
  final String name;
  final String? url;
  final double size;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final hue = _avatarHues[name.codeUnits.fold<int>(0, (a, b) => a + b) % _avatarHues.length];
    // Fond opaque (teinte mélangée au blanc) : reste lisible sur les cartes « nuit ».
    final fallback = Container(
      color: Color.alphaBlend(hue.withValues(alpha: 0.16), Colors.white),
      alignment: Alignment.center,
      child: Text(
        initials(name),
        style: TextStyle(color: hue, fontWeight: FontWeight.w800, fontSize: size * 0.36, letterSpacing: 0.5),
      ),
    );
    final circle = ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: url == null
            ? fallback
            : CachedNetworkImage(imageUrl: url!, fit: BoxFit.cover, errorWidget: (_, __, ___) => fallback),
      ),
    );
    if (!verified) return circle;
    return Stack(clipBehavior: Clip.none, children: [
      circle,
      Positioned(
        right: -2,
        bottom: -2,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: context.c.surface, shape: BoxShape.circle),
          child: Icon(Icons.verified_rounded, size: size * 0.32, color: context.c.info),
        ),
      ),
    ]);
  }
}

class RatingPill extends StatelessWidget {
  const RatingPill({super.key, required this.rating, this.count, this.dense = false});
  final double rating;
  final int? count;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final has = rating > 0;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(Icons.star_rounded, size: dense ? 15 : 17, color: has ? c.gold : c.muted.withValues(alpha: 0.5)),
      const SizedBox(width: 3),
      Text(
        has ? rating.toStringAsFixed(1) : 'Nouveau',
        style: context.t.labelMedium?.copyWith(color: c.ink, fontWeight: FontWeight.w700, fontSize: dense ? 12 : 13),
      ),
      if (count != null && count! > 0)
        Text(' ($count)', style: context.t.labelMedium?.copyWith(fontSize: dense ? 12 : 13)),
    ]);
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, this.size = 16});
  final int value;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (i) => Icon(Icons.star_rounded, size: size, color: i < value ? context.c.gold : context.c.border),
        ),
      );
}

enum Tone { primary, success, warning, danger, info, neutral, night }

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.tone = Tone.neutral, this.icon, this.dot = false});
  final String label;
  final Tone tone;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = switch (tone) {
      Tone.primary => c.primary,
      Tone.success => c.success,
      Tone.warning => c.warning,
      Tone.danger => c.danger,
      Tone.info => c.info,
      Tone.night => c.night,
      Tone.neutral => c.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: fg.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(R.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot) ...[
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 6),
        ],
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 4)],
        Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

Tone jobTone(JobStatus s) => switch (s) {
      JobStatus.open => Tone.primary,
      JobStatus.inProgress => Tone.info,
      JobStatus.completed => Tone.success,
      JobStatus.disputed => Tone.danger,
      _ => Tone.neutral,
    };

Tone applicationTone(ApplicationStatus s) => switch (s) {
      ApplicationStatus.pending => Tone.warning,
      ApplicationStatus.accepted => Tone.success,
      ApplicationStatus.rejected => Tone.danger,
      ApplicationStatus.withdrawn => Tone.neutral,
    };

/// Icône Material pour une catégorie (le backend stocke un nom d'icône libre).
IconData categoryIcon(String name) {
  final n = name.toLowerCase();
  const map = {
    'plomb': Icons.plumbing_rounded,
    'élec': Icons.electrical_services_rounded,
    'elec': Icons.electrical_services_rounded,
    'menuis': Icons.carpenter_rounded,
    'maçon': Icons.foundation_rounded,
    'macon': Icons.foundation_rounded,
    'btp': Icons.construction_rounded,
    'constr': Icons.construction_rounded,
    'peint': Icons.format_paint_rounded,
    'couture': Icons.checkroom_rounded,
    'textile': Icons.checkroom_rounded,
    'coiff': Icons.content_cut_rounded,
    'beaut': Icons.spa_rounded,
    'ménage': Icons.cleaning_services_rounded,
    'menage': Icons.cleaning_services_rounded,
    'nettoy': Icons.cleaning_services_rounded,
    'jardin': Icons.yard_rounded,
    'agri': Icons.agriculture_rounded,
    'transport': Icons.local_shipping_rounded,
    'livr': Icons.delivery_dining_rounded,
    'méca': Icons.car_repair_rounded,
    'meca': Icons.car_repair_rounded,
    'auto': Icons.car_repair_rounded,
    'info': Icons.computer_rounded,
    'tech': Icons.computer_rounded,
    'digital': Icons.computer_rounded,
    'cuisin': Icons.restaurant_rounded,
    'traiteur': Icons.restaurant_rounded,
    'cours': Icons.school_rounded,
    'format': Icons.school_rounded,
    'climat': Icons.ac_unit_rounded,
    'froid': Icons.ac_unit_rounded,
    'santé': Icons.medical_services_rounded,
    'photo': Icons.photo_camera_rounded,
    'événem': Icons.celebration_rounded,
    'sécu': Icons.shield_rounded,
  };
  for (final e in map.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return Icons.handyman_rounded;
}

// ═════════════════════════════════════════════════════════════════════════════
// Structure
// ═════════════════════════════════════════════════════════════════════════════

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.subtitle});
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.lg, Gap.page - 8, Gap.sm + 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.t.titleLarge),
              if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: context.t.bodySmall)],
            ]),
          ),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(textStyle: context.t.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_forward_rounded, size: 16),
              ]),
            ),
        ]),
      );
}

/// Carte cliquable avec bordure fine.
class Tile extends StatelessWidget {
  const Tile({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(Gap.md), this.color});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: color ?? c.surface,
      borderRadius: BorderRadius.circular(R.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(R.md),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R.md),
            border: Border.all(color: c.border),
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class IconBubble extends StatelessWidget {
  const IconBubble(this.icon, {super.key, this.color, this.size = 44});
  final IconData icon;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final col = color ?? context.c.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: col.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, color: col, size: size * 0.5),
    );
  }
}

class MetaItem extends StatelessWidget {
  const MetaItem(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: context.c.muted),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: context.t.bodySmall, overflow: TextOverflow.ellipsis)),
      ]);
}

// ═════════════════════════════════════════════════════════════════════════════
// Cartes métier
// ═════════════════════════════════════════════════════════════════════════════

/// Carte prestataire verticale (carrousels).
class ProviderCard extends StatelessWidget {
  const ProviderCard({super.key, required this.p, this.onTap, this.width = 172});
  final ProviderProfile p;
  final VoidCallback? onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: width,
      child: Tile(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppAvatar(name: p.name, url: p.avatar, size: 52, verified: p.isVerified),
            const Spacer(),
            if (p.availability == Availability.available)
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  color: c.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text(p.name, style: context.t.titleSmall?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(p.headline, style: context.t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 10),
          Row(children: [
            RatingPill(rating: p.avgRating, dense: true),
            const Spacer(),
            if (p.hourlyRate != null)
              Text('${(p.hourlyRate! / 1000).toStringAsFixed(p.hourlyRate! % 1000 == 0 ? 0 : 1)}k/h',
                  style: context.t.labelMedium?.copyWith(color: c.ink, fontWeight: FontWeight.w700)),
          ]),
        ]),
      ),
    );
  }
}

/// Ligne prestataire (listes de résultats).
class ProviderTile extends StatelessWidget {
  const ProviderTile({super.key, required this.p, this.onTap});
  final ProviderProfile p;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      onTap: onTap,
      child: Row(children: [
        AppAvatar(name: p.name, url: p.avatar, size: 58, verified: p.isVerified),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(p.name, style: context.t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (p.isCertified) ...[const SizedBox(width: 6), Icon(Icons.workspace_premium_rounded, size: 17, color: c.gold)],
            ]),
            const SizedBox(height: 2),
            Text(p.headline, style: context.t.bodySmall?.copyWith(color: c.ink.withValues(alpha: 0.75))),
            const SizedBox(height: 8),
            Wrap(spacing: 12, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              RatingPill(rating: p.avgRating, count: p.totalReviews, dense: true),
              if (p.location.isNotEmpty) MetaItem(Icons.place_outlined, p.location),
              if (p.distanceKm != null) MetaItem(Icons.near_me_outlined, '${p.distanceKm} km'),
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (p.hourlyRate != null) ...[
            Text(fcfa(p.hourlyRate).replaceAll(' FCFA', ''), style: context.t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text('FCFA/h', style: context.t.bodySmall),
          ] else
            Icon(Icons.chevron_right_rounded, color: c.muted),
        ]),
      ]),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, this.onTap, this.showStatus = false, this.trailing});
  final Job job;
  final VoidCallback? onTap;
  final bool showStatus;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBubble(categoryIcon(job.categoryName ?? job.title), size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(job.title, style: context.t.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(
                [job.categoryName, job.type.label].whereType<String>().join(' · '),
                style: context.t.bodySmall,
              ),
            ]),
          ),
          if (showStatus)
            Tag(job.status.label, tone: jobTone(job.status), dot: true)
          else if (job.urgency == Urgency.high)
            const Tag('Urgent', tone: Tone.danger, icon: Icons.bolt_rounded),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: Wrap(spacing: 12, runSpacing: 4, children: [
              if (job.location.isNotEmpty) MetaItem(Icons.place_outlined, job.location),
              if (job.createdAt != null) MetaItem(Icons.schedule_rounded, timeAgo(job.createdAt)),
              if (job.applicationsCount > 0) MetaItem(Icons.people_alt_outlined, '${job.applicationsCount} en attente'),
            ]),
          ),
          trailing ??
              Text(budget(job.budgetMin, job.budgetMax),
                  style: context.t.titleSmall?.copyWith(color: c.primaryDeep, fontWeight: FontWeight.w800)),
        ]),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// États : chargement, vide, erreur
// ═════════════════════════════════════════════════════════════════════════════

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width, this.radius = R.sm});
  final double height;
  final double? width;
  final double radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _ctl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AnimatedBuilder(
      animation: _ctl,
      builder: (_, __) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: Color.lerp(c.surfaceAlt, c.border, _ctl.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.itemHeight = 96});
  final int count;
  final double itemHeight;
  @override
  Widget build(BuildContext context) => Column(
        children: List.generate(
          count,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Skeleton(height: itemHeight, radius: R.md),
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action, this.onAction});
  final IconData icon;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
          child: Icon(icon, size: 38, color: c.primary),
        ),
        const SizedBox(height: 18),
        Text(title, style: context.t.titleMedium, textAlign: TextAlign.center),
        if (message != null) ...[
          const SizedBox(height: 6),
          Text(message!, style: context.t.bodyMedium?.copyWith(color: c.muted), textAlign: TextAlign.center),
        ],
        if (action != null) ...[
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
            child: Text(action!),
          ),
        ],
      ]),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});
  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final net = error is ApiException && (error as ApiException).isNetwork;
    return EmptyState(
      icon: net ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
      title: net ? 'Pas de connexion' : 'Oups, un problème',
      message: error is ApiException ? error.toString() : 'Impossible de charger les données.',
      action: onRetry == null ? null : 'Réessayer',
      onAction: onRetry,
    );
  }
}

/// Affiche un AsyncValue avec états chargement / erreur cohérents.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.loading, this.onRetry});
  final AsyncValue<T> value;
  final Widget Function(T) data;
  final Widget? loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => value.when(
        skipLoadingOnRefresh: true,
        data: data,
        loading: () => loading ?? const Padding(padding: EdgeInsets.all(Gap.page), child: SkeletonList()),
        error: (e, _) => ErrorState(error: e, onRetry: onRetry),
      );
}

// ═════════════════════════════════════════════════════════════════════════════
// Retours utilisateur
// ═════════════════════════════════════════════════════════════════════════════

void showToast(BuildContext context, String message, {bool error = false}) {
  final c = context.c;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: error ? c.danger : c.success, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
    ));
}

String errorMessage(Object e) => e is ApiException ? e.message : 'Une erreur est survenue.';

Future<bool> confirm(BuildContext context, {required String title, required String message, String ok = 'Confirmer', bool danger = false}) async {
  final c = context.c;
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: ctx.t.titleLarge),
      content: Text(message, style: ctx.t.bodyMedium?.copyWith(color: c.muted)),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Annuler', style: TextStyle(color: c.muted))),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(minimumSize: const Size(110, 46), backgroundColor: danger ? c.danger : c.primary),
          child: Text(ok),
        ),
      ],
    ),
  );
  return res ?? false;
}

/// Bouton principal avec état de chargement.
class LoadingButton extends StatelessWidget {
  const LoadingButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: loading ? null : onPressed,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: loading
              ? SizedBox.square(
                  key: const ValueKey('l'),
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: context.c.onPrimary),
                )
              : Row(key: const ValueKey('t'), mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                  Text(label),
                ]),
        ),
      );
}
