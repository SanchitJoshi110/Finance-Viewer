import 'dart:async';
import 'package:flutter/material.dart';
import '../models/closing_stock_item.dart';
import '../models/financial_year_option.dart';
import '../services/closing_stock_repository.dart';
import '../services/http_closing_stock_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/connection_error_dialog.dart';
import 'item_stock_ledger_screen.dart';

const _pageSize = 15;
const _searchDebounce = Duration(milliseconds: 400);

String _formatQuantity(double quantity) {
  return quantity == quantity.roundToDouble() ? quantity.toStringAsFixed(0) : quantity.toStringAsFixed(2);
}

/// Closing stock — item catalog (ItemMaster) paginated/searched like
/// StockScreen, but each row also shows its current balance for the
/// selected financial year, see api_sqlserver/closing_stock.php. Tapping
/// an item opens its stock movement history (ItemStockLedgerScreen), same
/// as StockScreen.
class ClosingStockScreen extends StatefulWidget {
  final String companyCode;
  final String companyName;
  final FinancialYearOption financialYear;
  final ClosingStockRepository? repository;

  const ClosingStockScreen({
    super.key,
    required this.companyCode,
    required this.companyName,
    required this.financialYear,
    this.repository,
  });

  @override
  State<ClosingStockScreen> createState() => _ClosingStockScreenState();
}

class _ClosingStockScreenState extends State<ClosingStockScreen> {
  late final ClosingStockRepository _repository = widget.repository ?? HttpClosingStockRepository();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounceTimer;

  final _items = <ClosingStockItem>[];
  String _search = '';
  bool _isLoadingFirstPage = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore || _isLoadingFirstPage) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoadingFirstPage = true;
      _loadError = null;
      _items.clear();
      _hasMore = true;
    });

    try {
      final page = await _repository.fetchClosingStock(
        databaseName: widget.companyCode,
        financialYearSuffix: widget.financialYear.tableSuffix,
        limit: _pageSize,
        offset: 0,
        search: _search,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page);
        _hasMore = page.length == _pageSize;
        _isLoadingFirstPage = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _isLoadingFirstPage = false;
      });
      showConnectionErrorDialog(context, error);
    }
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);

    try {
      final page = await _repository.fetchClosingStock(
        databaseName: widget.companyCode,
        financialYearSuffix: widget.financialYear.tableSuffix,
        limit: _pageSize,
        offset: _items.length,
        search: _search,
      );
      if (!mounted) return;
      setState(() {
        _items.addAll(page);
        _hasMore = page.length == _pageSize;
        _isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      showConnectionErrorDialog(context, error);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounce, () {
      _search = value.trim();
      _loadFirstPage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Closing Stock'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.brandRed.withValues(alpha: 0.12),
              child: const Icon(Icons.person, size: 18, color: AppColors.brandRed),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search items...',
                      hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                      prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: Icon(Icons.tune, color: Colors.grey.shade600, size: 20),
                ),
              ],
            ),
          ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (_isLoadingFirstPage) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_loadError != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load closing stock.\n$_loadError',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  );
                }
                if (_items.isEmpty) {
                  return Center(
                    child: Text('No matching items', style: TextStyle(color: Colors.grey.shade600)),
                  );
                }

                return ListView.separated(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: _items.length + (_isLoadingMore ? 1 : 0),
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index >= _items.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                      );
                    }

                    final item = _items[index];
                    return _ClosingStockCard(
                      item: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ItemStockLedgerScreen(
                            itemId: item.itemId,
                            itemName: item.description,
                            itemCode: item.altCode,
                            companyCode: widget.companyCode,
                            companyName: widget.companyName,
                            financialYear: widget.financialYear,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosingStockCard extends StatelessWidget {
  final ClosingStockItem item;
  final VoidCallback onTap;

  const _ClosingStockCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'ID: ${item.itemId}',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (item.altCode.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.dateBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.altCode,
                        style: const TextStyle(color: AppColors.dateBlue, fontSize: 10.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.description,
                style: const TextStyle(color: AppColors.headerBackground, fontSize: 14.5, fontWeight: FontWeight.bold, height: 1.3),
              ),
              if (item.hsnCode.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'HSN: ${item.hsnCode}',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SIZE',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.size.isNotEmpty ? item.size : 'N/A',
                          style: const TextStyle(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UNIT',
                          style: TextStyle(color: AppColors.balanceOrange, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.unit.isNotEmpty ? item.unit : 'N/A',
                          style: const TextStyle(color: AppColors.dateBlue, fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'BALANCE',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 9.5, fontWeight: FontWeight.w600, letterSpacing: 0.3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatQuantity(item.balance),
                        style: TextStyle(
                          color: item.balance > 0 ? AppColors.debit : AppColors.credit,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
