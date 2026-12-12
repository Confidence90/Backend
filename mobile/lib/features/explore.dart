import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/router.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Catégorie présélectionnée (depuis l'accueil).
final exploreCategoryProvider = StateProvider<String?>((_) => null);

enum _Tab { providers, jobs }

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});
  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  late _Tab _tab = (ref.read(currentUserProvider)?.isProvider ?? false) ? _Tab.jobs : _Tab.providers;
  bool _availableOnly = false;
  bool _verifiedOnly = false;
  String _ordering = '-avg_rating';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _query = v.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final categoryId = ref.watch(exploreCategoryProvider);
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const [];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.page, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Explorer', style: display(context, size: 30)),
              const SizedBox(height: Gap.md),
              TextField(
                controller: _search,
                onChanged: _onSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: _tab == _Tab.providers ? 'Nom, métier, quartier…' : 'Titre, ville, besoin…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_Tab>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: _Tab.providers, label: Text('Prestataires'), icon: Icon(Icons.people_alt_outlined)),
                    ButtonSegment(value: _Tab.jobs, label: Text('Offres'), icon: Icon(Icons.work_outline_rounded)),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (s) => setState(() => _tab = s.first),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          // ── Filtres : catégories + options
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Gap.page),
              children: [
                if (_tab == _Tab.providers) ...[
                  _FilterChip(
                    label: 'Disponibles',
                    icon: Icons.circle,
                    iconColor: c.success,
                    selected: _availableOnly,
                    onTap: () => setState(() => _availableOnly = !_availableOnly),
                  ),
                  _FilterChip(
                    label: 'Vérifiés',
                    icon: Icons.verified_rounded,
                    iconColor: c.info,
                    selected: _verifiedOnly,
                    onTap: () => setState(() => _verifiedOnly = !_verifiedOnly),
                  ),
                  _SortChip(value: _ordering, onChanged: (v) => setState(() => _ordering = v)),
                  Container(width: 1, margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8), color: c.border),
                ],
                _FilterChip(
                  label: 'Toutes',
                  selected: categoryId == null,
                  onTap: () => ref.read(exploreCategoryProvider.notifier).state = null,
                ),
                for (final cat in cats)
                  _FilterChip(
                    label: cat.name,
                    icon: categoryIcon(cat.name),
                    selected: categoryId == cat.id,
                    onTap: () => ref.read(exploreCategoryProvider.notifier).state = categoryId == cat.id ? null : cat.id,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _tab == _Tab.providers
                  ? _ProviderResults(
                      key: const ValueKey('p'),
                      query: (
                        search: _query,
                        categoryId: categoryId,
                        availableOnly: _availableOnly,
                        verifiedOnly: _verifiedOnly,
                        ordering: _ordering,
                      ),
                    )
                  : _JobResults(key: const ValueKey('j'), query: (search: _query, categoryId: categoryId)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap, this.icon, this.iconColor});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        onSelected: (_) => onTap(),
        avatar: icon == null
            ? null
            : Icon(icon, size: icon == Icons.circle ? 10 : 16, color: selected ? c.background : (iconColor ?? c.primary)),
        label: Text(label),
        labelStyle: context.t.labelMedium?.copyWith(color: selected ? c.background : c.ink, fontWeight: FontWeight.w700),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;
  static const _options = {
    '-avg_rating': 'Mieux notés',
    '-completed_missions': 'Plus expérimentés',
    'hourly_rate': 'Moins chers',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<String>(
        initialValue: value,
        onSelected: onChanged,
        position: PopupMenuPosition.under,
        itemBuilder: (_) => [for (final e in _options.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
        child: Chip(
          avatar: Icon(Icons.swap_vert_rounded, size: 16, color: c.ink),
          label: Text(_options[value]!),
          labelStyle: context.t.labelMedium?.copyWith(color: c.ink, fontWeight: FontWeight.w700),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _ProviderResults extends ConsumerWidget {
  const _ProviderResults({super.key, required this.query});
  final ProviderQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(providerSearchProvider(query));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(providerSearchProvider(query).future),
      child: res.when(
        skipLoadingOnRefresh: true,
        loading: () => ListView(padding: const EdgeInsets.all(Gap.page), children: const [SkeletonList(count: 5, itemHeight: 90)]),
        error: (e, _) => ListView(children: [ErrorState(error: e, onRetry: () => ref.invalidate(providerSearchProvider(query)))]),
        data: (page) {
          if (page.results.isEmpty) {
            return ListView(children: const [
              EmptyState(
                icon: Icons.person_search_rounded,
                title: 'Aucun prestataire trouvé',
                message: 'Essayez une autre catégorie ou élargissez vos filtres.',
              ),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl),
            itemCount: page.results.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              if (i == 0) {
                return Text('${page.count} prestataire${page.count > 1 ? 's' : ''}', style: context.t.labelMedium);
              }
              final p = page.results[i - 1];
              return ProviderTile(p: p, onTap: () => context.push(Routes.provider(p.id), extra: p.phone));
            },
          );
        },
      ),
    );
  }
}

class _JobResults extends ConsumerWidget {
  const _JobResults({super.key, required this.query});
  final JobQuery query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(openJobsProvider(query));
    return RefreshIndicator(
      onRefresh: () => ref.refresh(openJobsProvider(query).future),
      child: res.when(
        skipLoadingOnRefresh: true,
        loading: () => ListView(padding: const EdgeInsets.all(Gap.page), children: const [SkeletonList(count: 4, itemHeight: 120)]),
        error: (e, _) => ListView(children: [ErrorState(error: e, onRetry: () => ref.invalidate(openJobsProvider(query)))]),
        data: (page) {
          if (page.results.isEmpty) {
            return ListView(children: const [
              EmptyState(icon: Icons.work_off_outlined, title: 'Aucune offre ouverte', message: 'Revenez bientôt, de nouvelles missions arrivent chaque jour.'),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl),
            itemCount: page.results.length + 1,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              if (i == 0) return Text('${page.count} offre${page.count > 1 ? 's' : ''} ouverte${page.count > 1 ? 's' : ''}', style: context.t.labelMedium);
              final j = page.results[i - 1];
              return JobCard(job: j, onTap: () => context.push(Routes.job(j.id)));
            },
          );
        },
      ),
    );
  }
}
