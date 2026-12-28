/// Shared date parsing and formatting utilities for BioLens lab reports and charts.
///
/// Extracted from the chart presentation layer (`trend_line_chart.dart`) to maintain
/// clean Separation of Concerns between utility logic and UI widgets.
DateTime? parseBioLensDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  // ISO format: YYYY-MM-DD (or full ISO-8601 timestamp)
  final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
  if (isoMatch != null) {
    final y = int.tryParse(isoMatch.group(1)!);
    final m = int.tryParse(isoMatch.group(2)!);
    final d = int.tryParse(isoMatch.group(3)!);
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d);
    }
  }

  // Display format: DD MMM YYYY (e.g. '26 OCT 2026')
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length == 3) {
    final day = int.tryParse(parts[0]);
    const months = {
      'JAN': 1,
      'FEB': 2,
      'MAR': 3,
      'APR': 4,
      'MAY': 5,
      'JUN': 6,
      'JUL': 7,
      'AUG': 8,
      'SEP': 9,
      'OCT': 10,
      'NOV': 11,
      'DEC': 12,
    };
    final month = months[parts[1].toUpperCase()];
    final year = int.tryParse(parts[2]);
    if (day != null && month != null && year != null) {
      return DateTime(year, month, day);
    }
  }

  return DateTime.tryParse(trimmed);
}

/// Formats a [DateTime] as a concise chart axis label (e.g. `'26 Oct'`).
String formatShortChartDate(DateTime dt) {
  const shortMonths = [
    '',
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
  return '${dt.day} ${shortMonths[dt.month]}';
}
