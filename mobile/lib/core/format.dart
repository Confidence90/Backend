import 'package:intl/intl.dart';

final _nf = NumberFormat.decimalPattern('fr');

/// Le format français sépare les milliers par U+202F (espace fine insécable),
/// absente de la police Fraunces : on la remplace par une espace insécable.
String _n(int v) => _nf.format(v).replaceAll('\u202f', '\u00a0');

/// 85000 → « 85 000 FCFA »
String fcfa(int? amount) => amount == null ? '—' : '${_n(amount)}\u00a0FCFA';

/// Fourchette budgétaire.
String budget(int? min, int? max) {
  if ((min ?? 0) == 0 && (max ?? 0) == 0) return 'À négocier';
  if (min != null && max != null && min != max) return '${_n(min)} – ${_n(max)}\u00a0FCFA';
  return fcfa(min ?? max);
}

String timeAgo(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return "À l'instant";
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  if (diff.inHours < 48) return 'Hier';
  if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
  if (diff.inDays < 30) return 'Il y a ${diff.inDays ~/ 7} sem.';
  return DateFormat('d MMM yyyy', 'fr').format(d);
}

String shortDate(DateTime? d) => d == null ? '—' : DateFormat('d MMM', 'fr').format(d);

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

/// Salutation selon l'heure.
String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Bonjour';
  if (h < 18) return 'Bon après-midi';
  return 'Bonsoir';
}

/// +22370000001 → « +223 70 00 00 01 »
String formatPhone(String phone) {
  final m = RegExp(r'^\+223(\d{8})$').firstMatch(phone.replaceAll(' ', ''));
  if (m == null) return phone;
  final d = m[1]!;
  return '+223 ${d.substring(0, 2)} ${d.substring(2, 4)} ${d.substring(4, 6)} ${d.substring(6)}';
}
