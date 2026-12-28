/// Shared date parsing and display formatting utilities for BioLens.
library;

const List<String> _shortMonths = [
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

const List<String> _upperMonths = [
  '',
  'JAN',
  'FEB',
  'MAR',
  'APR',
  'MAY',
  'JUN',
  'JUL',
  'AUG',
  'SEP',
  'OCT',
  'NOV',
  'DEC',
];

const List<String> _fullMonths = [
  '',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Parses both display dates ('26 OCT 2026') and ISO dates ('2026-10-26').
DateTime? parseBioLensDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
  if (isoMatch != null) {
    final y = int.tryParse(isoMatch.group(1)!);
    final m = int.tryParse(isoMatch.group(2)!);
    final d = int.tryParse(isoMatch.group(3)!);
    if (y != null && m != null && d != null) {
      return DateTime(y, m, d);
    }
  }

  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length == 3) {
    final day = int.tryParse(parts[0]);
    final monthIdx = _upperMonths.indexOf(parts[1].toUpperCase());
    final year = int.tryParse(parts[2]);
    if (day != null && monthIdx > 0 && year != null) {
      return DateTime(year, monthIdx, day);
    }
  }

  return DateTime.tryParse(trimmed);
}

/// Formats a DateTime into a compact chart axis label like '14 Oct'.
String formatShortChartDate(DateTime dt) =>
    '${dt.day} ${_shortMonths[dt.month]}';

/// Formats a DateTime into the standard BioLens report card format ('28 DEC 2026').
String formatBioLensDisplayDate(DateTime dt) {
  final dd = dt.day.toString().padLeft(2, '0');
  return '$dd ${_upperMonths[dt.month]} ${dt.year}';
}

/// Formats a DateTime into a full month-year group heading ('October 2026').
String formatMonthYearHeading(DateTime dt) =>
    '${_fullMonths[dt.month]} ${dt.year}';
