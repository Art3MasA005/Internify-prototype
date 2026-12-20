// Small formatting helpers shared by the UI and the domain.

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "20 Dec 2026"
String formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "2026-12-20" (used for deadlines in forms and storage).
String isoDate(DateTime d) => d.toIso8601String().substring(0, 10);

/// Midnight of today, for comparing against deadlines.
DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// 4 -> "★★★★☆"
String starsText(int n) => '★' * n + '☆' * (5 - n);

/// Basic phone check: optional +, 7–15 digits/spaces/dashes.
bool isValidPhone(String s) => RegExp(r'^\+?[0-9\s-]{7,15}$').hasMatch(s);
