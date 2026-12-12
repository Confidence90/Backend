// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/router.dart';
import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

// ═════════════════════════════════════════════════════════════════════════════
// Liste : « Mes offres » (client) / « Missions » (prestataire)
// ═════════════════════════════════════════════════════════════════════════════

class MyJobsScreen extends ConsumerStatefulWidget {
  const MyJobsScreen({super.key});
  @override
  ConsumerState<MyJobsScreen> createState() => _MyJobsScreenState();
}

class _MyJobsScreenState extends ConsumerState<MyJobsScreen> {
  int _tab = 0;
  static const _tabs = ['Actives', 'Terminées', 'Annulées'];

  static bool _inTab(Job j, int tab) => switch (tab) {
        0 => j.status == JobStatus.open || j.status == JobStatus.inProgress || j.status == JobStatus.draft,
        1 => j.status == JobStatus.completed,
        _ => j.status == JobStatus.cancelled || j.status == JobStatus.disputed,
      };

  @override
  Widget build(BuildContext context) {
    final isProvider = ref.watch(currentUserProvider)?.isProvider ?? false;
    final provider = isProvider ? assignedJobsProvider : myJobsProvider;
    final res = ref.watch(provider);
    final c = context.c;

    return Scaffold(
      floatingActionButton: isProvider
          ? null
          : FloatingActionButton.extended(
              onPressed: () => context.push(Routes.postJob),
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Publier', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, Gap.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(isProvider ? 'Mes missions' : 'Mes offres', style: display(context, size: 30)),
              const SizedBox(height: 4),
              Text(
                isProvider ? 'Les missions qui vous ont été confiées.' : 'Suivez vos offres et vos candidats.',
                style: context.t.bodyMedium?.copyWith(color: c.muted),
              ),
            ]),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              itemCount: _tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final count = (res.valueOrNull ?? const <Job>[]).where((j) => _inTab(j, i)).length;
                return ChoiceChip(
                  selected: _tab == i,
                  onSelected: (_) => setState(() => _tab = i),
                  label: Text(count > 0 ? '${_tabs[i]} · $count' : _tabs[i]),
                  labelStyle: context.t.labelMedium?.copyWith(
                    color: _tab == i ? c.background : c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(provider.future),
              child: AsyncView(
                value: res,
                onRetry: () => ref.invalidate(provider),
                data: (jobs) {
                  final list = jobs.where((j) => _inTab(j, _tab)).toList();
                  if (list.isEmpty) {
                    return ListView(children: [
                      EmptyState(
                        icon: _tab == 0 ? Icons.work_outline_rounded : Icons.history_rounded,
                        title: _tab == 0
                            ? (isProvider ? 'Aucune mission active' : 'Aucune offre active')
                            : 'Rien par ici',
                        message: _tab == 0
                            ? (isProvider
                                ? 'Postulez aux offres pour décrocher vos prochaines missions.'
                                : 'Publiez votre besoin : les prestataires vous répondront rapidement.')
                            : null,
                        action: _tab == 0 ? (isProvider ? 'Voir les offres' : 'Publier une mission') : null,
                        onAction: () => isProvider ? context.go(Routes.explore) : context.push(Routes.postJob),
                      ),
                    ]);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => JobCard(
                      job: list[i],
                      showStatus: true,
                      onTap: () => context.push(Routes.job(list[i].id)),
                    ),
                  );
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Détail d'une mission
// ═════════════════════════════════════════════════════════════════════════════

class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.jobId});
  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(jobDetailProvider(jobId));
    return Scaffold(
      appBar: AppBar(title: const Text('Mission')),
      body: AsyncView(
        value: res,
        onRetry: () => ref.invalidate(jobDetailProvider(jobId)),
        data: (job) => _JobDetailBody(job: job),
      ),
    );
  }
}

class _JobDetailBody extends ConsumerStatefulWidget {
  const _JobDetailBody({required this.job});
  final Job job;
  @override
  ConsumerState<_JobDetailBody> createState() => _JobDetailBodyState();
}

class _JobDetailBodyState extends ConsumerState<_JobDetailBody> {
  String? _busy;

  Job get job => widget.job;

  Future<void> _run(String key, Future<void> Function() action, {String? success}) async {
    setState(() => _busy = key);
    try {
      await action();
      ref.invalidate(jobDetailProvider(job.id));
      ref.invalidate(myJobsProvider);
      ref.invalidate(assignedJobsProvider);
      if (mounted && success != null) showToast(context, success);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final me = ref.watch(currentUserProvider)!;
    final repo = ref.read(jobsRepoProvider);
    final isOwner = job.clientId == me.id;
    final isAssigned = job.assignedToId == me.id;
    final canReview = job.status == JobStatus.completed && (isOwner || isAssigned);
    final reviewed = canReview ? ref.watch(hasReviewedProvider(job.id)) : null;

    // ── Action principale (barre du bas)
    Widget? bottom;
    if (isOwner && job.status == JobStatus.inProgress) {
      bottom = LoadingButton(
        label: 'Marquer comme terminée',
        icon: Icons.task_alt_rounded,
        loading: _busy == 'complete',
        onPressed: () async {
          final ok = await confirm(context,
              title: 'Mission terminée ?',
              message: 'Confirmez que ${job.assignedName ?? 'le prestataire'} a bien réalisé la mission. Vous pourrez ensuite le noter.');
          if (ok) await _run('complete', () => repo.complete(job.id), success: 'Mission terminée. Merci !');
          if (ok && mounted) _openReview(job.assignedToId!, job.assignedName ?? 'le prestataire');
        },
      );
    } else if (!isOwner && me.isProvider && job.status == JobStatus.open && job.myApplication == null) {
      bottom = FilledButton.icon(
        onPressed: () => _openApply(),
        icon: const Icon(Icons.send_rounded),
        label: const Text('Postuler à cette mission'),
      );
    } else if (canReview && reviewed?.valueOrNull == false) {
      final revieweeId = isOwner ? job.assignedToId : job.clientId;
      final name = isOwner ? (job.assignedName ?? 'le prestataire') : job.clientName;
      if (revieweeId != null) {
        bottom = FilledButton.icon(
          onPressed: () => _openReview(revieweeId, name),
          icon: const Icon(Icons.star_rounded),
          label: Text(isOwner ? 'Noter le prestataire' : 'Noter le client'),
        );
      }
    }

    return Column(children: [
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(jobDetailProvider(job.id).future),
          child: ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl), children: [
            // ── En-tête
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBubble(categoryIcon(job.categoryName ?? job.title), size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Tag(job.status.label, tone: jobTone(job.status), dot: true),
                    if (job.urgency == Urgency.high) const Tag('Urgent', tone: Tone.danger, icon: Icons.bolt_rounded),
                  ]),
                  const SizedBox(height: 8),
                  Text(job.title, style: display(context, size: 24)),
                ]),
              ),
            ]),
            const SizedBox(height: Gap.lg),
            // ── Budget
            NightCard(
              padding: const EdgeInsets.all(18),
              radius: R.md,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(job.agreedPrice != null ? 'Prix convenu' : 'Budget',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
                    const SizedBox(height: 4),
                    Text(job.agreedPrice != null ? fcfa(job.agreedPrice) : budget(job.budgetMin, job.budgetMax),
                        style: display(context, size: 24, color: Colors.white)),
                  ]),
                ),
                Icon(Icons.payments_rounded, color: c.gold, size: 30),
              ]),
            ),
            const SizedBox(height: Gap.md),
            // ── Infos clés
            Tile(
              child: Column(children: [
                _InfoRow(Icons.category_outlined, 'Type', [job.type.label, if (job.categoryName != null) job.categoryName!].join(' · ')),
                _InfoRow(Icons.place_outlined, 'Lieu', [job.address, job.location].where((s) => s.isNotEmpty).join(', ')),
                _InfoRow(Icons.event_outlined, 'Début', job.startDate == null ? 'Dès que possible' : shortDate(job.startDate)),
                _InfoRow(Icons.timer_outlined, 'Délai', job.urgency.label),
                _InfoRow(Icons.schedule_rounded, 'Publiée', timeAgo(job.createdAt), last: true),
              ]),
            ),
            if (job.description.isNotEmpty) ...[
              const SizedBox(height: Gap.lg),
              Text('Description', style: context.t.titleMedium),
              const SizedBox(height: 8),
              Text(job.description, style: context.t.bodyLarge?.copyWith(color: c.ink.withValues(alpha: 0.85))),
            ],
            // ── Client (vu par le prestataire)
            if (!isOwner) ...[
              const SizedBox(height: Gap.lg),
              Text('Client', style: context.t.titleMedium),
              const SizedBox(height: 8),
              Tile(
                child: Row(children: [
                  AppAvatar(name: job.clientName, size: 44),
                  const SizedBox(width: 12),
                  Expanded(child: Text(job.clientName, style: context.t.titleSmall)),
                  if (isAssigned && job.clientPhone != null)
                    IconButton.filledTonal(
                      onPressed: () => launchUrl(Uri.parse('tel:${job.clientPhone}')),
                      icon: const Icon(Icons.call_rounded),
                    ),
                ]),
              ),
            ],
            // ── Ma candidature (prestataire)
            if (job.myApplication != null) ...[
              const SizedBox(height: Gap.lg),
              Text('Votre candidature', style: context.t.titleMedium),
              const SizedBox(height: 8),
              _ApplicationCard(app: job.myApplication!, mine: true),
            ],
            // ── Prestataire retenu (client)
            if (isOwner && job.assignedName != null) ...[
              const SizedBox(height: Gap.lg),
              Text('Prestataire retenu', style: context.t.titleMedium),
              const SizedBox(height: 8),
              Tile(
                child: Row(children: [
                  AppAvatar(name: job.assignedName!, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(job.assignedName!, style: context.t.titleSmall),
                      if (job.agreedPrice != null) Text('Prix convenu : ${fcfa(job.agreedPrice)}', style: context.t.bodySmall),
                    ]),
                  ),
                  Icon(Icons.handshake_rounded, color: c.success),
                ]),
              ),
            ],
            // ── Candidatures (client)
            if (isOwner && job.status == JobStatus.open) ...[
              const SizedBox(height: Gap.lg),
              Row(children: [
                Text('Candidatures', style: context.t.titleMedium),
                const SizedBox(width: 8),
                Tag('${job.applications.length}', tone: Tone.primary),
              ]),
              const SizedBox(height: 8),
              if (job.applications.isEmpty)
                Tile(
                  child: Row(children: [
                    IconBubble(Icons.hourglass_top_rounded, color: c.warning),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Pas encore de candidature. Les prestataires sont notifiés.', style: context.t.bodyMedium)),
                  ]),
                )
              else
                for (final a in job.applications)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ApplicationCard(
                      app: a,
                      busy: _busy,
                      onAccept: a.status == ApplicationStatus.pending
                          ? () async {
                              final ok = await confirm(context,
                                  title: 'Retenir ${a.applicantName} ?',
                                  message: 'La mission démarre et les autres candidatures seront automatiquement déclinées.',
                                  ok: 'Retenir');
                              if (ok) await _run('accept-${a.id}', () => repo.accept(job.id, a.id), success: '${a.applicantName} a été retenu·e.');
                            }
                          : null,
                      onReject: a.status == ApplicationStatus.pending
                          ? () => _run('reject-${a.id}', () => repo.reject(job.id, a.id), success: 'Candidature déclinée.')
                          : null,
                    ),
                  ),
              const SizedBox(height: Gap.sm),
              TextButton.icon(
                onPressed: _busy != null
                    ? null
                    : () async {
                        final ok = await confirm(context,
                            title: 'Annuler cette offre ?', message: 'Les prestataires ne pourront plus postuler.', ok: "Annuler l'offre", danger: true);
                        if (ok) await _run('cancel', () => repo.cancel(job.id), success: 'Offre annulée.');
                      },
                style: TextButton.styleFrom(foregroundColor: c.danger),
                icon: const Icon(Icons.block_rounded, size: 18),
                label: const Text("Annuler l'offre"),
              ),
            ],
            if (canReview && reviewed?.valueOrNull == true) ...[
              const SizedBox(height: Gap.lg),
              Tile(
                color: c.success.withValues(alpha: 0.08),
                child: Row(children: [
                  Icon(Icons.check_circle_rounded, color: c.success),
                  const SizedBox(width: 10),
                  const Expanded(child: Text('Vous avez noté cette mission. Merci !')),
                ]),
              ),
            ],
          ]),
        ),
      ),
      if (bottom != null)
        Container(
          padding: EdgeInsets.fromLTRB(Gap.page, 12, Gap.page, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
          child: SizedBox(width: double.infinity, child: bottom),
        ),
    ]);
  }

  Future<void> _openApply() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ApplySheet(job: job),
    );
    if (sent == true) {
      ref.invalidate(jobDetailProvider(job.id));
      if (mounted) showToast(context, 'Candidature envoyée ! Le client a été notifié.');
    }
  }

  Future<void> _openReview(String revieweeId, String name) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ReviewSheet(jobId: job.id, revieweeId: revieweeId, revieweeName: name),
    );
    if (sent == true) {
      ref.invalidate(hasReviewedProvider(job.id));
      ref.invalidate(myProfileProvider);
      if (mounted) showToast(context, 'Merci pour votre avis !');
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.value, {this.last = false});
  final IconData icon;
  final String label;
  final String value;
  final bool last;
  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 19, color: context.c.muted),
        const SizedBox(width: 10),
        SizedBox(width: 72, child: Text(label, style: context.t.bodySmall)),
        Expanded(child: Text(value, style: context.t.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.app, this.onAccept, this.onReject, this.busy, this.mine = false});
  final JobApplication app;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final String? busy;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (!mine) ...[AppAvatar(name: app.applicantName, size: 44), const SizedBox(width: 12)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!mine) Text(app.applicantName, style: context.t.titleSmall),
              Text(
                [
                  app.proposedPrice != null ? fcfa(app.proposedPrice) : 'Prix non proposé',
                  if (app.availableDate != null) 'dispo. ${shortDate(app.availableDate)}',
                ].join(' · '),
                style: mine ? context.t.titleSmall : context.t.bodySmall,
              ),
            ]),
          ),
          Tag(app.status.label, tone: applicationTone(app.status), dot: true),
        ]),
        if (app.coverLetter.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(app.coverLetter, style: context.t.bodyMedium?.copyWith(color: c.ink.withValues(alpha: 0.85))),
        ],
        if (onAccept != null || onReject != null) ...[
          const SizedBox(height: 14),
          Row(children: [
            if (app.applicantPhone != null)
              IconButton.outlined(
                tooltip: 'Appeler',
                onPressed: () => launchUrl(Uri.parse('tel:${app.applicantPhone}')),
                style: IconButton.styleFrom(side: BorderSide(color: c.border)),
                icon: const Icon(Icons.call_outlined, size: 20),
              ),
            const Spacer(),
            OutlinedButton(
              onPressed: busy != null ? null : onReject,
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
              child: busy == 'reject-${app.id}'
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Décliner'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: busy != null ? null : onAccept,
              style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
              child: busy == 'accept-${app.id}'
                  ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onPrimary))
                  : const Text('Retenir'),
            ),
          ]),
        ],
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Feuilles : candidature & avis
// ═════════════════════════════════════════════════════════════════════════════

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, MediaQuery.viewInsetsOf(context).bottom + Gap.lg),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: display(context, size: 24)),
            const SizedBox(height: 4),
            Text(subtitle, style: context.t.bodyMedium?.copyWith(color: context.c.muted)),
            const SizedBox(height: Gap.lg),
            child,
          ]),
        ),
      );
}

class ApplySheet extends ConsumerStatefulWidget {
  const ApplySheet({super.key, required this.job});
  final Job job;
  @override
  ConsumerState<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends ConsumerState<ApplySheet> {
  final _price = TextEditingController();
  final _letter = TextEditingController();
  DateTime? _date;
  bool _loading = false;

  @override
  void dispose() {
    _price.dispose();
    _letter.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _loading = true);
    try {
      await ref.read(jobsRepoProvider).apply(
            widget.job.id,
            coverLetter: _letter.text.trim(),
            proposedPrice: int.tryParse(_price.text),
            availableDate: _date,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: 'Postuler',
      subtitle: '${widget.job.title} · budget ${budget(widget.job.budgetMin, widget.job.budgetMax)}',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _price,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Votre prix (FCFA)', prefixIcon: Icon(Icons.payments_outlined)),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 16)),
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 180)),
              initialDate: _date ?? DateTime.now(),
            );
            if (d != null) setState(() => _date = d);
          },
          icon: const Icon(Icons.event_available_outlined),
          label: Text(_date == null ? 'Disponible à partir du… (facultatif)' : 'Disponible le ${shortDate(_date)}'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _letter,
          maxLines: 4,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Message au client',
            hintText: 'Présentez votre expérience pour ce type de travail…',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: Gap.sm),
        LoadingButton(label: 'Envoyer ma candidature', icon: Icons.send_rounded, loading: _loading, onPressed: _send),
      ]),
    );
  }
}

class ReviewSheet extends ConsumerStatefulWidget {
  const ReviewSheet({super.key, required this.jobId, required this.revieweeId, required this.revieweeName});
  final String jobId;
  final String revieweeId;
  final String revieweeName;
  @override
  ConsumerState<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<ReviewSheet> {
  static const _minComment = 20; // MinLengthValidator(20) du modèle Review
  static const _labels = ['', 'Décevant', 'Passable', 'Bien', 'Très bien', 'Excellent !'];
  int _rating = 0;
  final _comment = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _comment.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _loading = true);
    try {
      await ref.read(reviewsRepoProvider).create(
            jobId: widget.jobId,
            revieweeUserId: widget.revieweeId,
            rating: _rating,
            comment: _comment.text,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final len = _comment.text.trim().length;
    final tooShort = len > 0 && len < _minComment;
    return _SheetFrame(
      title: 'Votre avis compte',
      subtitle: 'Comment s’est passée la mission avec ${widget.revieweeName}\u00a0?',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 1; i <= 5; i++)
            IconButton(
              iconSize: 42,
              tooltip: '$i sur 5',
              onPressed: () {
                HapticFeedback.selectionClick();
                setState(() => _rating = i);
              },
              icon: AnimatedScale(
                scale: i <= _rating ? 1.1 : 1,
                duration: const Duration(milliseconds: 160),
                child: Icon(Icons.star_rounded, color: i <= _rating ? c.gold : c.border),
              ),
            ),
        ]),
        SizedBox(
          height: 22,
          child: Center(child: Text(_labels[_rating], style: context.t.titleSmall?.copyWith(color: c.gold))),
        ),
        const SizedBox(height: Gap.md),
        TextField(
          controller: _comment,
          maxLines: 4,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Commentaire (facultatif)',
            hintText: 'Ponctualité, qualité du travail, communication…',
            alignLabelWithHint: true,
            errorText: tooShort ? 'Encore ${_minComment - len} caractère(s) — $_minComment minimum.' : null,
          ),
        ),
        const SizedBox(height: Gap.sm),
        LoadingButton(
          label: "Publier l'avis",
          loading: _loading,
          onPressed: _rating == 0 || tooShort ? null : _send,
        ),
      ]),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Publier une mission (client)
// ═════════════════════════════════════════════════════════════════════════════

class PostJobScreen extends ConsumerStatefulWidget {
  const PostJobScreen({super.key});
  @override
  ConsumerState<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends ConsumerState<PostJobScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _city = TextEditingController(text: 'Bamako');
  final _district = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  String? _categoryId;
  JobType _type = JobType.mission;
  Urgency _urgency = Urgency.medium;
  DateTime? _start;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_title, _desc, _city, _district, _min, _max]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(jobsRepoProvider).create({
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'job_type': _type.api,
        'urgency': _urgency.name,
        'city': _city.text.trim(),
        if (_district.text.trim().isNotEmpty) 'district': _district.text.trim(),
        if (_min.text.isNotEmpty) 'budget_min': int.parse(_min.text),
        if (_max.text.isNotEmpty) 'budget_max': int.parse(_max.text),
        if (_categoryId != null) 'category_id': _categoryId,
        if (_start != null) 'start_date': _start!.toIso8601String().substring(0, 10),
      });
      ref.invalidate(myJobsProvider);
      if (!mounted) return;
      showToast(context, 'Mission publiée ! Les prestataires vont être notifiés.');
      context.pop();
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const [];
    String? required(String? v) => (v ?? '').trim().isEmpty ? 'Champ requis.' : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle mission')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 120), children: [
          _Step(n: 1, title: 'Votre besoin'),
          TextFormField(
            controller: _title,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Titre', hintText: 'Ex. Réparer une fuite sous l’évier'),
            validator: required,
          ),
          const SizedBox(height: 4),
          TextFormField(
            controller: _desc,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Décrivez le travail, le matériel disponible, les contraintes…',
              alignLabelWithHint: true,
            ),
            validator: required,
          ),
          const SizedBox(height: Gap.md),
          Text('Catégorie', style: context.t.labelMedium),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final cat in cats)
              ChoiceChip(
                selected: _categoryId == cat.id,
                onSelected: (s) => setState(() => _categoryId = s ? cat.id : null),
                avatar: Icon(categoryIcon(cat.name), size: 16, color: _categoryId == cat.id ? c.background : c.primary),
                label: Text(cat.name),
                labelStyle: context.t.labelMedium?.copyWith(color: _categoryId == cat.id ? c.background : c.ink, fontWeight: FontWeight.w700),
              ),
          ]),
          _Step(n: 2, title: 'Où et quand'),
          Row(children: [
            Expanded(
              child: TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'Ville'), validator: required),
            ),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _district, decoration: const InputDecoration(labelText: 'Quartier'))),
          ]),
          const SizedBox(height: 12),
          SegmentedButton<Urgency>(
            showSelectedIcon: false,
            segments: [for (final u in Urgency.values) ButtonSegment(value: u, label: Text(u.label))],
            selected: {_urgency},
            onSelectionChanged: (s) => setState(() => _urgency = s.first),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft, padding: const EdgeInsets.symmetric(horizontal: 16)),
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
                initialDate: _start ?? DateTime.now(),
              );
              if (d != null) setState(() => _start = d);
            },
            icon: const Icon(Icons.event_outlined),
            label: Text(_start == null ? 'Date de début (facultatif)' : 'Début le ${shortDate(_start)}'),
          ),
          _Step(n: 3, title: 'Budget'),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _min,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Min (FCFA)'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _max,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Max (FCFA)'),
                validator: (v) {
                  final min = int.tryParse(_min.text), max = int.tryParse(v ?? '');
                  return (min != null && max != null && min > max) ? 'Max < min' : null;
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<JobType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Type de contrat'),
            items: [for (final t in JobType.values) DropdownMenuItem(value: t, child: Text(t.label))],
            onChanged: (t) => setState(() => _type = t ?? JobType.mission),
          ),
        ]),
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(Gap.page, 12, Gap.page, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
        child: LoadingButton(label: 'Publier la mission', icon: Icons.campaign_rounded, loading: _loading, onPressed: _submit),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.title});
  final int n;
  final String title;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(top: Gap.lg, bottom: Gap.md),
      child: Row(children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
          child: Text('$n', style: TextStyle(color: c.background, fontWeight: FontWeight.w800, fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Text(title, style: context.t.titleMedium),
      ]),
    );
  }
}
