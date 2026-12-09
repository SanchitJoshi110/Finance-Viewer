import 'package:flutter/foundation.dart';

class ScannedCartLine {
  final int itemId;
  final String itemName;
  final int? unitId;
  final int quantity;

  const ScannedCartLine({
    required this.itemId,
    required this.itemName,
    required this.unitId,
    required this.quantity,
  });
}

class _CartLineData {
  final String itemName;
  final int? unitId;
  int quantity;

  _CartLineData({required this.itemName, required this.unitId, required this.quantity});
}

/// In-memory cart for one Scan Stock session. Holds only what a scan
/// yields (itemId + itemName + unitId + quantity); a repeat scan of the
/// same itemId adds 1, and the +/- buttons on the Cart screen adjust it
/// directly. Decrementing below 1 removes the line.
class ScanCartController extends ChangeNotifier {
  final Map<int, _CartLineData> _lineByItemId = {};

  List<ScannedCartLine> get lines => [
        for (final entry in _lineByItemId.entries)
          ScannedCartLine(
            itemId: entry.key,
            itemName: entry.value.itemName,
            unitId: entry.value.unitId,
            quantity: entry.value.quantity,
          ),
      ];

  int get lineCount => _lineByItemId.length;

  void addScannedItem(int itemId, String itemName, int? unitId) {
    final existing = _lineByItemId[itemId];
    if (existing != null) {
      existing.quantity += 1;
    } else {
      _lineByItemId[itemId] = _CartLineData(itemName: itemName, unitId: unitId, quantity: 1);
    }
    notifyListeners();
  }

  void incrementQuantity(int itemId) {
    final line = _lineByItemId[itemId];
    if (line == null) return;
    line.quantity += 1;
    notifyListeners();
  }

  void decrementQuantity(int itemId) {
    final line = _lineByItemId[itemId];
    if (line == null) return;
    if (line.quantity <= 1) {
      _lineByItemId.remove(itemId);
    } else {
      line.quantity -= 1;
    }
    notifyListeners();
  }

  void clear() {
    _lineByItemId.clear();
    notifyListeners();
  }
}
