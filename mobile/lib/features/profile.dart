import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../app/router.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'provider_detail.dart';

// ═════════════════════════════════════════════════════════════════════════════
// Profil
// ═════════════════════════════════════════════════════════════════════════════

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final user = ref.watch(currentUserProvider);
    if (user == null) return const SizedBox.shrink();
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, Gap.xl), children: [
          Text('Profil', style: display(context, size: 30)),
          const SizedBox(height: Gap.md),
          // ── Carte identité
          NightCard(
            child: Row(children: [
              AppAvatar(name: user.fullName, url: profile?.avatar, size: 64, verified: profile?.isVerified ?? false),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.fullName, style: display(context, size: 22, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(formatPhone(user.phone), style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(R.pill),
                    ),
                    child: Text(user.role.label,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ]),
              ),
            ]),
          ),
          if (user.isProvider && profile != null) ...[
            const SizedBox(height: Gap.md),
            Row(children: [
              _MiniStat(value: profile.avgRating > 0 ? profile.avgRating.toStringAsFixed(1) : '—', label: 'Note', icon: Icons.star_rounded, color: c.gold),
              const SizedBox(width: 10),
              _MiniStat(value: '${profile.completedMissions}', label: 'Missions', icon: Icons.task_alt_rounded, color: c.success),
              const SizedBox(width: 10),
              _MiniStat(value: '${profile.completionScore}%', label: 'Profil', icon: Icons.donut_large_rounded, color: c.primary),
            ]),
          ],
          const SizedBox(height: Gap.lg),
          _Group(title: 'Mon compte', items: [
            _Item(Icons.edit_outlined, user.isProvider ? 'Modifier mon profil pro' : 'Modifier mes informations',
                onTap: () => context.push(Routes.editProfile)),
            if (user.isProvider) ...[
              _Item(Icons.visibility_outlined, 'Voir mon profil public',
                  onTap: profile == null ? null : () => context.push(Routes.provider(profile.id))),
              _Item(Icons.photo_library_outlined, 'Mon portfolio',
                  trailing: profile == null ? null : '${profile.portfolio.length}', onTap: () => context.push(Routes.portfolio)),
              _Item(Icons.star_outline_rounded, 'Avis reçus', onTap: () => context.push(Routes.myReviews)),
            ],
            _Item(Icons.account_balance_wallet_outlined, 'Portefeuille', onTap: () => context.push(Routes.wallet)),
            _Item(Icons.notifications_none_rounded, 'Notifications', onTap: () => context.push(Routes.notifications)),
          ]),
          const SizedBox(height: Gap.lg),
          _Group(title: 'Apparence', items: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('Clair')),
                  ButtonSegment(value: ThemeMode.system, label: Text('Système')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Sombre')),
                ],
                selected: {themeMode},
                onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
              ),
            ),
          ]),
          const SizedBox(height: Gap.lg),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await confirm(context, title: 'Se déconnecter ?', message: 'Vous devrez saisir un nouveau code SMS pour revenir.', ok: 'Déconnexion', danger: true);
              if (ok) await ref.read(authProvider.notifier).logout();
            },
            style: OutlinedButton.styleFrom(foregroundColor: c.danger, side: BorderSide(color: c.danger.withValues(alpha: 0.4))),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
          ),
          const SizedBox(height: Gap.lg),
          Center(child: Text('BaaraLink · ${AppConfig.apiOrigin}', style: context.t.bodySmall)),
        ]),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label, required this.icon, required this.color});
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Tile(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: display(context, size: 20)),
            Text(label, style: context.t.bodySmall),
          ]),
        ),
      );
}

class _Item {
  const _Item(this.icon, this.label, {this.onTap, this.trailing});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? trailing;
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.items});
  final String title;
  final List<Object> items; // _Item ou Widget
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title.toUpperCase(), style: context.t.labelMedium?.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w800)),
      ),
      Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(R.md),
          border: Border.all(color: c.border),
        ),
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(indent: 56, color: c.border),
            if (items[i] is _Item)
              ListTile(
                onTap: (items[i] as _Item).onTap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
                leading: Icon((items[i] as _Item).icon, color: c.ink),
                title: Text((items[i] as _Item).label, style: context.t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if ((items[i] as _Item).trailing != null)
                    Text((items[i] as _Item).trailing!, style: context.t.labelMedium),
                  Icon(Icons.chevron_right_rounded, color: c.muted),
                ]),
              )
            else
              items[i] as Widget,
          ],
        ]),
      ),
    ]);
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Modifier le profil
// ═════════════════════════════════════════════════════════════════════════════

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final AppUser _user = ref.read(currentUserProvider)!;
  late final _first = TextEditingController(text: _user.firstName);
  late final _last = TextEditingController(text: _user.lastName);
  final _bio = TextEditingController();
  final _city = TextEditingController();
  final _district = TextEditingController();
  final _rate = TextEditingController();
  final _minRate = TextEditingController();
  ExperienceLevel _exp = ExperienceLevel.beginner;
  Availability _avail = Availability.available;
  final Set<String> _cats = {};
  final Set<String> _skills = {};
  bool _prefilled = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_first, _last, _bio, _city, _district, _rate, _minRate]) {
      c.dispose();
    }
    super.dispose();
  }

  void _prefill(ProviderProfile p) {
    if (_prefilled) return;
    _prefilled = true;
    _bio.text = p.bio;
    _city.text = p.city;
    _district.text = p.district;
    _rate.text = p.hourlyRate?.toString() ?? '';
    _minRate.text = p.minRate?.toString() ?? '';
    _exp = p.experience;
    _avail = p.availability;
    _cats.addAll(p.categories.map((c) => c.id));
    _skills.addAll(p.skills.map((s) => s.id));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_first.text.trim() != _user.firstName || _last.text.trim() != _user.lastName) {
        await ref.read(authProvider.notifier).updateName(firstName: _first.text, lastName: _last.text);
      }
      if (_user.isProvider) {
        await ref.read(profilesRepoProvider).updateMe({
          'bio': _bio.text.trim(),
          'city': _city.text.trim(),
          'district': _district.text.trim(),
          'experience_level': _exp.name,
          'availability': _avail.name,
          'hourly_rate': int.tryParse(_rate.text),
          'min_rate': int.tryParse(_minRate.text),
          'category_ids': _cats.toList(),
          'skill_ids': _skills.toList(),
        });
        ref.invalidate(myProfileProvider);
      }
      if (!mounted) return;
      showToast(context, 'Profil enregistré.');
      context.pop();
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final profileRes = ref.watch(myProfileProvider);
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const [];
    if (profileRes.valueOrNull != null) _prefill(profileRes.valueOrNull!);
    final availableSkills = cats.where((cat) => _cats.contains(cat.id)).expand((cat) => cat.skills).toList();
    String? required(String? v) => (v ?? '').trim().isEmpty ? 'Champ requis.' : null;
    final num = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: const Text('Modifier le profil')),
      body: _user.isProvider && profileRes.isLoading && !_prefilled
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 120), children: [
                Text('Identité', style: context.t.titleMedium),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: _first, decoration: const InputDecoration(labelText: 'Prénom'), validator: required)),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _last, decoration: const InputDecoration(labelText: 'Nom'), validator: required)),
                ]),
                if (_user.isProvider) ...[
                  const SizedBox(height: Gap.lg),
                  Text('Présentation', style: context.t.titleMedium),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bio,
                    maxLines: 4,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Bio',
                      hintText: 'Votre parcours, vos spécialités, ce qui vous distingue…',
                      alignLabelWithHint: true,
                    ),
                  ),
                  Row(children: [
                    Expanded(child: TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'Ville'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextFormField(controller: _district, decoration: const InputDecoration(labelText: 'Quartier'))),
                  ]),
                  const SizedBox(height: Gap.lg),
                  Text('Métiers', style: context.t.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final cat in cats)
                      FilterChip(
                        selected: _cats.contains(cat.id),
                        onSelected: (s) => setState(() {
                          if (s) {
                            _cats.add(cat.id);
                          } else {
                            _cats.remove(cat.id);
                            _skills.removeAll(cat.skills.map((x) => x.id));
                          }
                        }),
                        avatar: Icon(categoryIcon(cat.name), size: 16, color: _cats.contains(cat.id) ? c.background : c.primary),
                        label: Text(cat.name),
                        labelStyle: context.t.labelMedium?.copyWith(
                          color: _cats.contains(cat.id) ? c.background : c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ]),
                  if (availableSkills.isNotEmpty) ...[
                    const SizedBox(height: Gap.md),
                    Text('Compétences', style: context.t.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final s in availableSkills)
                        FilterChip(
                          selected: _skills.contains(s.id),
                          onSelected: (v) => setState(() => v ? _skills.add(s.id) : _skills.remove(s.id)),
                          label: Text(s.name),
                          labelStyle: context.t.labelMedium?.copyWith(
                            color: _skills.contains(s.id) ? c.background : c.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ]),
                  ],
                  const SizedBox(height: Gap.lg),
                  Text('Expérience & tarifs', style: context.t.titleMedium),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ExperienceLevel>(
                    initialValue: _exp,
                    decoration: const InputDecoration(labelText: "Niveau d'expérience"),
                    items: [
                      for (final e in ExperienceLevel.values) DropdownMenuItem(value: e, child: Text('${e.label} (${e.range})')),
                    ],
                    onChanged: (e) => setState(() => _exp = e ?? _exp),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _rate,
                        keyboardType: TextInputType.number,
                        inputFormatters: num,
                        decoration: const InputDecoration(labelText: 'Tarif horaire (FCFA)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _minRate,
                        keyboardType: TextInputType.number,
                        inputFormatters: num,
                        decoration: const InputDecoration(labelText: 'Minimum (FCFA)'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SegmentedButton<Availability>(
                    showSelectedIcon: false,
                    segments: [for (final a in Availability.values) ButtonSegment(value: a, label: Text(a.label))],
                    selected: {_avail},
                    onSelectionChanged: (s) => setState(() => _avail = s.first),
                  ),
                ],
              ]),
            ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(Gap.page, 12, Gap.page, 12 + MediaQuery.paddingOf(context).bottom),
        decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border))),
        child: LoadingButton(label: 'Enregistrer', loading: _saving, onPressed: _save),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Portfolio
// ═════════════════════════════════════════════════════════════════════════════

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});
  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  bool _uploading = false;

  Future<void> _add() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 85);
    if (file == null || !mounted) return;
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final ctl = TextEditingController();
        return AlertDialog(
          title: const Text('Titre de la réalisation'),
          content: TextField(controller: ctl, autofocus: true, decoration: const InputDecoration(hintText: 'Ex. Salle de bain carrelée')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, ''), child: const Text('Passer')),
            FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: const Text('Ajouter')),
          ],
        );
      },
    );
    if (title == null) return;
    setState(() => _uploading = true);
    try {
      await ref.read(profilesRepoProvider).addPortfolio(bytes: await file.readAsBytes(), fileName: file.name, title: title);
      ref.invalidate(myProfileProvider);
      if (mounted) showToast(context, 'Réalisation ajoutée.');
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = ref.watch(myProfileProvider);
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('Mon portfolio')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploading ? null : _add,
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
        icon: _uploading
            ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2, color: c.onPrimary))
            : const Icon(Icons.add_photo_alternate_outlined),
        label: const Text('Ajouter', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: AsyncView(
        value: res,
        onRetry: () => ref.invalidate(myProfileProvider),
        data: (p) {
          final items = p?.portfolio ?? const <PortfolioItem>[];
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.photo_library_outlined,
              title: 'Montrez votre savoir-faire',
              message: 'Les profils avec des photos de réalisations reçoivent bien plus de demandes.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 100),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.8),
            itemCount: items.length,
            itemBuilder: (_, i) => ClipRRect(
              borderRadius: BorderRadius.circular(R.md),
              child: Stack(fit: StackFit.expand, children: [
                CachedNetworkImage(imageUrl: items[i].image, fit: BoxFit.cover),
                if (items[i].title.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
                      ),
                      child: Text(items[i].title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700), maxLines: 2),
                    ),
                  ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Avis reçus
// ═════════════════════════════════════════════════════════════════════════════

class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider)!;
    final res = ref.watch(reviewsForUserProvider(me.id));
    final profile = ref.watch(myProfileProvider).valueOrNull;
    final c = context.c;
    return Scaffold(
      appBar: AppBar(title: const Text('Avis reçus')),
      body: AsyncView(
        value: res,
        onRetry: () => ref.invalidate(reviewsForUserProvider(me.id)),
        data: (list) => ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl), children: [
          if (profile != null)
            NightCard(
              child: Row(children: [
                Text(profile.avgRating > 0 ? profile.avgRating.toStringAsFixed(1) : '—', style: display(context, size: 48, color: Colors.white)),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  StarRow(value: profile.avgRating.round(), size: 20),
                  const SizedBox(height: 4),
                  Text('${profile.totalReviews} avis · ${profile.responseRate}% de réponse',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.75))),
                ]),
              ]),
            ),
          const SizedBox(height: Gap.lg),
          if (list.isEmpty)
            EmptyState(
              icon: Icons.star_outline_rounded,
              title: 'Pas encore d’avis',
              message: 'Vos clients pourront vous noter à la fin de chaque mission.',
              action: null,
              onAction: null,
            )
          else
            for (final r in list) ReviewTile(review: r),
          if (list.isNotEmpty) Text('Les avis sont publiés après chaque mission terminée.', style: context.t.bodySmall?.copyWith(color: c.muted)),
        ]),
      ),
    );
  }
}
