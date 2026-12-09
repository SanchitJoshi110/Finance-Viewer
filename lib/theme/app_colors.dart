import 'package:flutter/material.dart';

/// Central palette so statement widgets stay visually consistent.
class AppColors {
  AppColors._();

  static const headerBackground = Color(0xFF14141F);
  static const balanceOrange = Color(0xFFFF7A1A);
  static const brandRed = Color(0xFFE0342D);
  static const debit = Color(0xFF2E9E5B);
  static const credit = Color(0xFFE5484D);
  static const dateBlue = Color(0xFF2F6FE4);
  static const actionPill = Color(0xFF1F6F78);
  static const rowStripe = Color(0xFFF3F5FA);
  static const summaryBackground = Color(0xFF14141F);

  /// Cart screen's item-count badge (Scan Stock) — a distinct indigo
  /// accent from the approved Cart screen mockup, separate from the
  /// existing teal actionPill.
  static const cartBadge = Color(0xFF5B5FC7);

  /// Soft app-wide background gradient (Splash, Firm Selection, Financial
  /// Year selection) — the same two colors and direction everywhere for a
  /// consistent look across the pre-login flow.
  static const backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3F3F6), Color(0xFFEDE9F5)],
  );
}
