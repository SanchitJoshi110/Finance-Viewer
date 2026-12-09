/// Horizontal padding that scales with the available width, so content
/// breathes on large screens (tablet/desktop/web) instead of looking
/// cramped, while staying compact on small phones. The content itself
/// always fills the full width — only the padding around it adjusts.
double responsiveHorizontalPadding(double width) {
  if (width < 360) return 10;
  if (width < 600) return 16;
  if (width < 900) return 28;
  if (width < 1200) return 48;
  return 72;
}

/// Below this width, a 5th Balance column would crowd Date/Particulars/
/// Debit/Credit onto a narrow phone. Below it, the running balance shows
/// as a small caption line under each row instead of its own column.
bool showsBalanceColumn(double width) => width >= 640;
