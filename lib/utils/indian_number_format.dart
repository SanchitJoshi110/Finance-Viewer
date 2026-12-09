/// Formats a money amount with Indian digit grouping — last three digits,
/// then groups of two (e.g. 1234567.89 -> "12,34,567.89": ten-lakh/lakh,
/// ten-thousand/thousand, hundreds/tens/ones). Single source of truth for
/// every amount shown in the app, on screen or in a PDF, so the convention
/// can't drift between screens. Always [decimals] places (paise); negatives
/// get a leading '-'.
String formatIndianAmount(double value, {int decimals = 2}) {
  final isNegative = value < 0;
  final parts = value.abs().toStringAsFixed(decimals).split('.');
  final wholeDigits = parts[0];

  String grouped;
  if (wholeDigits.length <= 3) {
    grouped = wholeDigits;
  } else {
    final lastThree = wholeDigits.substring(wholeDigits.length - 3);
    final rest = wholeDigits.substring(0, wholeDigits.length - 3);
    final restGroups = <String>[];
    for (var i = rest.length; i > 0; i -= 2) {
      final start = i - 2 < 0 ? 0 : i - 2;
      restGroups.insert(0, rest.substring(start, i));
    }
    grouped = '${restGroups.join(',')},$lastThree';
  }

  final sign = isNegative ? '-' : '';
  return parts.length > 1 ? '$sign$grouped.${parts[1]}' : '$sign$grouped';
}
