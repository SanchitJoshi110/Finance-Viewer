import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/account_summary.dart';
import '../models/financial_year_option.dart';
import '../services/http_item_lookup_repository.dart';
import '../services/http_scanned_item_submission_repository.dart';
import '../services/item_lookup_repository.dart';
import '../services/scan_lookup_handler.dart';
import '../services/scanned_item_submission_repository.dart';
import '../state/scan_cart_controller.dart';
import '../theme/app_colors.dart';
import '../utils/responsive.dart';
import 'scanner_screen.dart';
import 'web_image_scanner_screen.dart';

// A code typed manually must start with a letter — never a digit. This
// is how a valid ItemAltCode is distinguished from a stray number the
// user might type by mistake (item IDs/quantities are purely numeric).
final _manualCodeStartsWithLetter = RegExp(r'^[A-Za-z]');

/// Cart for one Scan Stock session against the selected account. Starts
/// empty; "Scan items" opens the scanner, which adds each valid scan here.
class CartScreen extends StatefulWidget {
  final AccountSummary account;
  final FinancialYearOption financialYear;
  final String databaseName;
  final ScanCartController? cart;
  final ScannedItemSubmissionRepository? submissionRepository;
  final ItemLookupRepository? itemLookupRepository;

  const CartScreen({
    super.key,
    required this.account,
    required this.financialYear,
    required this.databaseName,
    this.cart,
    this.submissionRepository,
    this.itemLookupRepository,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final ScanCartController _cart = widget.cart ?? ScanCartController();
  late final ScannedItemSubmissionRepository _submissionRepository =
      widget.submissionRepository ?? HttpScannedItemSubmissionRepository();
  late final ItemLookupRepository _itemLookupRepository =
      widget.itemLookupRepository ?? HttpItemLookupRepository();
  final _manualCodeController = TextEditingController();
  bool _isSubmitting = false;
  bool _isAddingManualCode = false;

  @override
  void dispose() {
    // Only dispose a cart this screen created itself — a cart passed in
    // (e.g. by a test) is owned by whoever created it.
    if (widget.cart == null) _cart.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  void _openScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => kIsWeb
            ? WebImageScannerScreen(cart: _cart, databaseName: widget.databaseName)
            : ScannerScreen(cart: _cart, databaseName: widget.databaseName),
      ),
    );
  }

  Future<void> _handleManualAdd() async {
    if (_isAddingManualCode) return;

    final code = _manualCodeController.text.trim();
    if (code.isEmpty) return;

    if (!_manualCodeStartsWithLetter.hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code must start with a letter, not a digit.')),
      );
      return;
    }

    setState(() => _isAddingManualCode = true);

    // Same lookup + add-to-cart pipeline a camera scan uses — a manually
    // typed code is handled identically from this point on.
    final errorMessage = await resolveScannedBarcode(
      repository: _itemLookupRepository,
      cart: _cart,
      databaseName: widget.databaseName,
      rawValue: code,
    );

    if (!mounted) return;
    setState(() => _isAddingManualCode = false);

    if (errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage)));
      return;
    }

    HapticFeedback.mediumImpact();
    _manualCodeController.clear();
    FocusScope.of(context).unfocus();
  }

  // Guards both the AppBar back button and the system/phone back
  // gesture — leaving with items still in the cart silently loses them,
  // and they can only come back by scanning every code again.
  Future<bool> _confirmDiscardCart() async {
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard cart?'),
        content: const Text(
          'All items will be deleted from the cart and will have to be scanned again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return shouldLeave == true;
  }

  Future<void> _handleSubmit() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit items'),
        content: const Text('Do you want to submit all the items?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSubmitting = true);
    try {
      await _submissionRepository.submitScannedItems(
        databaseName: widget.databaseName,
        financialYearSuffix: widget.financialYear.tableSuffix,
        accountId: widget.account.id,
        items: _cart.lines,
      );
      if (!mounted) return;
      _cart.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Submission successful')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not submit items. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _cart,
      builder: (_, _) {
        final lines = _cart.lines;
        final totalUnits = lines.fold<int>(
          0,
          (sum, line) => sum + line.quantity,
        );
        return PopScope(
          canPop: lines.isEmpty,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            final shouldLeave = await _confirmDiscardCart();
            if (!mounted) return;
            // Guarded by the `mounted` check directly above; the
            // analyzer doesn't trace it through this PopScope callback.
            // ignore: use_build_context_synchronously
            if (shouldLeave) Navigator.of(context).pop();
          },
          child: Scaffold(
            backgroundColor: AppColors.rowStripe,
            appBar: AppBar(
              backgroundColor: AppColors.rowStripe,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black87),
            ),
            body: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding = responsiveHorizontalPadding(
                    constraints.maxWidth,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: horizontalPadding,
                        ),
                        child: _CartHeader(
                          accountName: widget.account.name,
                          financialYearLabel: widget.financialYear.label,
                          itemCount: _cart.lineCount,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: lines.isEmpty
                            ? const _EmptyCartMessage()
                            : _CartLineList(
                                cart: _cart,
                                horizontalPadding: horizontalPadding,
                              ),
                      ),
                      if (lines.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            0,
                            horizontalPadding,
                            12,
                          ),
                          child: _TotalUnitsCard(totalUnits: totalUnits),
                        ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          12,
                        ),
                        child: _ManualCodeEntryRow(
                          controller: _manualCodeController,
                          isBusy: _isAddingManualCode,
                          onAdd: _handleManualAdd,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          0,
                          horizontalPadding,
                          16,
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: _openScanner,
                                icon: const Icon(Icons.qr_code_scanner),
                                label: const Text(
                                  'Scan items',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandRed,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton.icon(
                                onPressed: (lines.isEmpty || _isSubmitting)
                                    ? null
                                    : _handleSubmit,
                                icon: _isSubmitting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline),
                                label: Text(
                                  _isSubmitting ? 'Submitting…' : 'Submit',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.dateBlue,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: AppColors.dateBlue
                                      .withValues(alpha: 0.12),
                                  disabledForegroundColor: AppColors.dateBlue
                                      .withValues(alpha: 0.45),
                                  elevation: 0,
                                  shape: const StadiumBorder(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CartHeader extends StatelessWidget {
  final String accountName;
  final String financialYearLabel;
  final int itemCount;

  const _CartHeader({
    required this.accountName,
    required this.financialYearLabel,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context) {
    final itemCountLabel = itemCount == 1 ? '1 item' : '$itemCount items';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.dateBlue.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today,
                size: 12,
                color: AppColors.dateBlue,
              ),
              const SizedBox(width: 6),
              Text(
                'FINANCIAL YEAR: $financialYearLabel',
                style: const TextStyle(
                  color: AppColors.dateBlue,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Text(
                'Cart',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.cartBadge.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.cartBadge,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    itemCountLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cartBadge,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              Icons.storefront_outlined,
              size: 15,
              color: Colors.blueGrey.shade400,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                accountName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey.shade400,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyCartMessage extends StatelessWidget {
  const _EmptyCartMessage();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      size: 40,
                      color: Colors.grey.shade400,
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: AppColors.actionPill,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.qr_code_scanner,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.grey.shade500,
                ),
                children: const [
                  TextSpan(text: 'Tap '),
                  TextSpan(
                    text: 'Scan items',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandRed,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' below to begin QR Code scanning warehouse inventory',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualCodeEntryRow extends StatelessWidget {
  final TextEditingController controller;
  final bool isBusy;
  final VoidCallback onAdd;

  const _ManualCodeEntryRow({
    required this.controller,
    required this.isBusy,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: Colors.grey.shade300)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'OR ENTER CODE MANUALLY',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
            Expanded(child: Divider(color: Colors.grey.shade300)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.keyboard_outlined, size: 18, color: Colors.grey.shade400),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        enabled: !isBusy,
                        textCapitalization: TextCapitalization.characters,
                        onSubmitted: (_) => onAdd(),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          hintText: 'Enter Item / Alt Code',
                          hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                        ),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isBusy ? null : onAdd,
                icon: isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.add, size: 18),
                label: const Text('Add', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dateBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TotalUnitsCard extends StatelessWidget {
  final int totalUnits;

  const _TotalUnitsCard({required this.totalUnits});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Text(
              'Total Units Scanned',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.dateBlue,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$totalUnits Units',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLineList extends StatelessWidget {
  final ScanCartController cart;
  final double horizontalPadding;

  const _CartLineList({required this.cart, required this.horizontalPadding});

  @override
  Widget build(BuildContext context) {
    final lines = cart.lines;
    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemCount: lines.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final line = lines[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.rowStripe,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  (line.itemName.isNotEmpty
                          ? line.itemName
                          : 'Item ID: ${line.itemId}')
                      .toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _QuantityStepper(
                quantity: line.quantity,
                onDecrement: () => _handleDecrement(context, cart, line),
                onIncrement: () => cart.incrementQuantity(line.itemId),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Pressing "-" at quantity 1 would remove the line entirely, and the
// item can only get back into the cart by scanning its code again — so
// this confirms first instead of silently deleting it.
Future<void> _handleDecrement(
  BuildContext context,
  ScanCartController cart,
  ScannedCartLine line,
) async {
  if (line.quantity > 1) {
    cart.decrementQuantity(line.itemId);
    return;
  }

  final shouldRemove = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remove item?'),
      content: const Text('Item will be deleted from the cart.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );

  if (shouldRemove == true) {
    cart.decrementQuantity(line.itemId);
  }
}

class _QuantityStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(icon: Icons.remove, onTap: onDecrement),
          SizedBox(
            width: 26,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
          ),
          _StepperButton(icon: Icons.add, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepperButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 16, color: Colors.black87),
        ),
      ),
    );
  }
}
