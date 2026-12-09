import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:multiproviewer/models/scanned_item.dart';
import 'package:multiproviewer/screens/web_image_scanner_screen.dart';
import 'package:multiproviewer/services/item_lookup_repository.dart';
import 'package:multiproviewer/state/scan_cart_controller.dart';

class _FakeItemLookupRepository implements ItemLookupRepository {
  _FakeItemLookupRepository({this.result, this.shouldThrow = false});

  final ScannedItem? result;
  final bool shouldThrow;

  @override
  Future<ScannedItem?> fetchItemByBarcode({required String databaseName, required String barcode}) async {
    if (shouldThrow) throw Exception('connection failed');
    return result;
  }
}

void main() {
  Future<void> pumpScreen(
    WidgetTester tester, {
    required ScanCartController cart,
    required Future<Uint8List?> Function() pickImageBytes,
    required Future<String?> Function(Uint8List) decode,
    ItemLookupRepository? repository,
  }) async {
    await tester.pumpWidget(MaterialApp(
      home: WebImageScannerScreen(
        cart: cart,
        databaseName: 'WSML',
        repository: repository ?? _FakeItemLookupRepository(result: const ScannedItem(itemId: 5, itemName: 'Widget A')),
        pickImageBytes: pickImageBytes,
        decode: decode,
      ),
    ));
  }

  testWidgets('decoded QR + found item: adds to cart and pops back to the caller', (tester) async {
    final cart = ScanCartController();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => WebImageScannerScreen(
                  cart: cart,
                  databaseName: 'WSML',
                  repository:
                      _FakeItemLookupRepository(result: const ScannedItem(itemId: 5, itemName: 'Widget A')),
                  pickImageBytes: () async => Uint8List.fromList([1, 2, 3]),
                  decode: (_) async => '{"itemId":5}',
                ),
              ),
            ),
            child: const Text('open scanner'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('open scanner'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Take or choose photo'));
    await tester.pumpAndSettle();

    expect(cart.lineCount, 1);
    expect(cart.lines.single.itemId, 5);
    expect(find.text('open scanner'), findsOneWidget); // back on the caller screen
    expect(find.text('Take or choose photo'), findsNothing);
  });

  testWidgets('user cancels the picker: stays idle, no error shown', (tester) async {
    final cart = ScanCartController();
    await pumpScreen(
      tester,
      cart: cart,
      pickImageBytes: () async => null,
      decode: (_) async => 'should not be called',
    );

    await tester.tap(find.text('Take or choose photo'));
    await tester.pumpAndSettle();

    expect(cart.lineCount, 0);
    expect(find.text('Take or choose photo'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('decode finds no QR code: shows a message and stays on screen', (tester) async {
    final cart = ScanCartController();
    await pumpScreen(
      tester,
      cart: cart,
      pickImageBytes: () async => Uint8List.fromList([1, 2, 3]),
      decode: (_) async => null,
    );

    await tester.tap(find.text('Take or choose photo'));
    await tester.pumpAndSettle();

    expect(cart.lineCount, 0);
    expect(find.textContaining('Could not read a code in that photo'), findsOneWidget);
    expect(find.text('Take or choose photo'), findsOneWidget);
  });

  testWidgets('decoded code not found in ItemMaster: shows unrecognized message', (tester) async {
    final cart = ScanCartController();
    await pumpScreen(
      tester,
      cart: cart,
      pickImageBytes: () async => Uint8List.fromList([1, 2, 3]),
      decode: (_) async => '{"itemId":999}',
      repository: _FakeItemLookupRepository(result: null),
    );

    await tester.tap(find.text('Take or choose photo'));
    await tester.pumpAndSettle();

    expect(cart.lineCount, 0);
    expect(find.text('Unrecognized code. Try scanning again.'), findsOneWidget);
  });

  testWidgets('lookup throws: shows connection error message', (tester) async {
    final cart = ScanCartController();
    await pumpScreen(
      tester,
      cart: cart,
      pickImageBytes: () async => Uint8List.fromList([1, 2, 3]),
      decode: (_) async => '{"itemId":5}',
      repository: _FakeItemLookupRepository(shouldThrow: true),
    );

    await tester.tap(find.text('Take or choose photo'));
    await tester.pumpAndSettle();

    expect(cart.lineCount, 0);
    expect(find.text('Could not look up item. Check your connection and try again.'), findsOneWidget);
  });
}
