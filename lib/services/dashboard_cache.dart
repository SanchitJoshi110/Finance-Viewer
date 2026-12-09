import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Stale-while-revalidate cache for the Home dashboard's aggregates (see
/// MainMenuScreen) — a plain SharedPreferences blob rather than a drift
/// table (see CachedCompanyRepository for that pattern), since this is
/// one small JSON object per company+year+day, not a reactive list.
///
/// Keyed by company + financial year + *today's date*, so it naturally
/// "expires" at midnight — "today's bills" genuinely is a different
/// figure on a new day, so a stale cache from yesterday should never be
/// shown as if it were today's.
class DashboardCache {
  DashboardCache._();
  static final DashboardCache instance = DashboardCache._();

  static const _keyPrefix = 'dashboard_cache_v1_';

  String _keyFor(String companyCode, String financialYearSuffix) {
    final today = DateTime.now();
    final dateKey = '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
    return '$_keyPrefix${companyCode}_${financialYearSuffix}_$dateKey';
  }

  Future<Map<String, dynamic>?> read(String companyCode, String financialYearSuffix) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(companyCode, financialYearSuffix));
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null; // Corrupt/old-shape entry — treat as a cache miss.
    }
  }

  Future<void> write(String companyCode, String financialYearSuffix, Map<String, dynamic> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(companyCode, financialYearSuffix), jsonEncode(json));
  }
}
