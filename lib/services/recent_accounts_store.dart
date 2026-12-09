import '../models/account_summary.dart';

/// Tracks the last 2 accounts the user opened a statement for. In-memory
/// only (resets on app restart) — no persistence requirement yet.
class RecentAccountsStore {
  RecentAccountsStore._();
  static final instance = RecentAccountsStore._();

  static const _maxEntries = 2;
  final List<AccountSummary> _recent = [];

  List<AccountSummary> get recent => List.unmodifiable(_recent);

  void markViewed(AccountSummary account) {
    _recent.removeWhere((a) => a.id == account.id);
    _recent.insert(0, account);
    if (_recent.length > _maxEntries) {
      _recent.removeRange(_maxEntries, _recent.length);
    }
  }
}
