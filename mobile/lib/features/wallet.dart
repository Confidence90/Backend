// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Portefeuille : historique GET /payments/ (payeur ou bénéficiaire).
/// Le backend n'expose pas encore de solde ni de retrait : le solde est calculé.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final me = ref.watch(currentUserProvider)!;
    final res = ref.watch(transactionsProvider);
    final txs = res.valueOrNull ?? const <Transaction>[];
    final ok = txs.where((t) => t.isSuccess);
    final balance = ok.fold<int>(0, (s, t) => s + t.signedFor(me.id));
    final pending = txs.where((t) => t.status == 'pending' && t.payeeId == me.id).fold<int>(0, (s, t) => s + t.netAmount);
    final received = ok.where((t) => t.payeeId == me.id && t.type != 'withdrawal').fold<int>(0, (s, t) => s + t.netAmount);
    final spent = ok.where((t) => t.payerId == me.id).fold<int>(0, (s, t) => s + t.grossAmount);

    return Scaffold(
      appBar: AppBar(title: const Text('Portefeuille')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(transactionsProvider.future),
        child: ListView(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl), children: [
          NightCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('Solde estimé', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
                const Spacer(),
                Icon(Icons.account_balance_wallet_rounded, color: c.gold),
              ]),
              const SizedBox(height: 8),
              Text(res.hasValue ? fcfa(balance) : '—', style: display(context, size: 36, color: Colors.white)),
              if (pending > 0) ...[
                const SizedBox(height: 6),
                Text('+ ${fcfa(pending)} en attente', style: TextStyle(color: c.gold, fontWeight: FontWeight.w700)),
              ],
              const SizedBox(height: 18),
              Row(children: [
                _Mini(label: 'Reçu', value: fcfa(received), icon: Icons.south_west_rounded, color: c.success),
                const SizedBox(width: 10),
                _Mini(label: 'Payé', value: fcfa(spent), icon: Icons.north_east_rounded, color: c.primary),
              ]),
            ]),
          ),
          const SizedBox(height: Gap.md),
          Row(children: [
            for (final (label, color) in [('Orange Money', const Color(0xFFFF7900)), ('Wave', const Color(0xFF1DC8F2)), ('Moov', const Color(0xFF0066B3))])
              Expanded(
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(R.sm),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    Flexible(child: Text(label, style: context.t.labelMedium?.copyWith(color: c.ink), overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: Gap.lg),
          Text('Historique', style: context.t.titleLarge),
          const SizedBox(height: Gap.sm),
          AsyncView(
            value: res,
            onRetry: () => ref.invalidate(transactionsProvider),
            loading: const SkeletonList(count: 4, itemHeight: 64),
            data: (list) => list.isEmpty
                ? const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Aucune transaction',
                    message: 'Vos paiements de missions apparaîtront ici.',
                  )
                : Column(children: [
                    for (final t in list)
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: _TxTile(t: t, me: me.id)),
                  ]),
          ),
        ]),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(R.sm),
          ),
          child: Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 12)),
                Text(value,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );
}

class _TxTile extends StatelessWidget {
  const _TxTile({required this.t, required this.me});
  final Transaction t;
  final String me;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final amount = t.signedFor(me);
    final incoming = amount >= 0;
    final tone = switch (t.status) {
      'success' => Tone.success,
      'pending' => Tone.warning,
      'failed' => Tone.danger,
      _ => Tone.neutral,
    };
    return Tile(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        IconBubble(incoming ? Icons.south_west_rounded : Icons.north_east_rounded,
            color: incoming ? c.success : c.primary, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.description.isEmpty ? 'Paiement de mission' : t.description,
                style: context.t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text('${t.providerLabel} · ${timeAgo(t.createdAt)}', style: context.t.bodySmall),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${incoming ? '+' : '−'}${fcfa(amount.abs()).replaceAll(' FCFA', '')}',
              style: context.t.titleSmall?.copyWith(color: incoming ? c.success : c.ink, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Tag(t.statusLabel, tone: tone),
        ]),
      ]),
    );
  }
}
