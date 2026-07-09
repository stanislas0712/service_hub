/// Petits utilitaires de formatage de date, sans dépendre de
/// l'initialisation des données de locale d'`intl` (évite un setup
/// asynchrone supplémentaire juste pour ça).
const _moisFr = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];
const _moisEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatDate(DateTime date, {required bool fr}) {
  final mois = fr ? _moisFr : _moisEn;
  return '${date.day} ${mois[date.month - 1]} ${date.year}';
}

/// Temps relatif ("il y a 5 min", "il y a 2 h", "il y a 3 j").
String relativeTime(DateTime date, {required bool fr}) {
  final minutes = DateTime.now().difference(date).inMinutes;
  if (minutes < 60) return fr ? 'il y a $minutes min' : '$minutes min ago';
  final heures = (minutes / 60).round();
  if (heures < 24) return fr ? 'il y a $heures h' : '$heures h ago';
  final jours = (heures / 24).round();
  return fr ? 'il y a $jours j' : '$jours d ago';
}
