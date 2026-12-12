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

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  static (IconData, Color Function(BaaraColors)) _style(String type) => switch (type) {
        'new_application' => (Icons.person_add_alt_1_rounded, (c) => c.primary),
        'app_accepted' => (Icons.celebration_rounded, (c) => c.success),
        'app_rejected' => (Icons.do_not_disturb_on_outlined, (c) => c.muted),
        'job_completed' => (Icons.task_alt_rounded, (c) => c.success),
        'new_review' => (Icons.star_rounded, (c) => c.gold),
        'payment_received' => (Icons.payments_rounded, (c) => c.success),
        'match_found' => (Icons.auto_awesome_rounded, (c) => c.info),
        _ => (Icons.notifications_rounded, (c) => c.night),
      };

  static String _bucket(DateTime? d) {
    if (d == null) return 'Plus ancien';
    final now = DateTime.now();
    final day = DateTime(d.year, d.month, d.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return "Aujourd'hui";
    if (diff == 1) return 'Hier';
    if (diff < 7) return 'Cette semaine';
    return 'Plus ancien';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadCountProvider);
    final c = context.c;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
              child: const Text('Tout lire'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(notificationsProvider.future),
        child: AsyncView(
          value: res,
          onRetry: () => ref.invalidate(notificationsProvider),
          data: (list) {
            if (list.isEmpty) {
              return ListView(children: const [
                EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'Tout est calme',
                  message: 'Vous serez prévenu ici des candidatures, missions et avis.',
                ),
              ]);
            }
            final groups = <String, List<AppNotification>>{};
            for (final n in list) {
              groups.putIfAbsent(_bucket(n.createdAt), () => []).add(n);
            }
            return ListView(padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl), children: [
              for (final g in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: Gap.md, bottom: Gap.sm),
                  child: Text(g.key.toUpperCase(),
                      style: context.t.labelMedium?.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                ),
                for (final n in g.value)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Builder(builder: (context) {
                      final (icon, color) = _style(n.type);
                      return Tile(
                        color: n.isRead ? c.surface : c.primarySoft.withValues(alpha: 0.55),
                        onTap: () {
                          ref.read(notificationsProvider.notifier).markRead(n.id);
                          if (n.jobId != null) context.push(Routes.job(n.jobId!));
                        },
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          IconBubble(icon, color: color(c), size: 42),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(
                                  child: Text(n.title,
                                      style: context.t.titleSmall?.copyWith(fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800)),
                                ),
                                if (!n.isRead)
                                  Container(width: 8, height: 8, decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle)),
                              ]),
                              const SizedBox(height: 3),
                              Text(n.body, style: context.t.bodyMedium?.copyWith(color: c.ink.withValues(alpha: 0.8))),
                              const SizedBox(height: 6),
                              Text(timeAgo(n.createdAt), style: context.t.bodySmall),
                            ]),
                          ),
                        ]),
                      );
                    }),
                  ),
              ],
            ]);
          },
        ),
      ),
    );
  }
}
