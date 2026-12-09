import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/account_statement.dart';
import '../models/credit_note_print_data.dart';
import '../models/invoice_print_data.dart';
import '../models/item_stock_ledger.dart';
import '../models/trial_balance.dart';
import 'credit_note_pdf_builder.dart';
import 'invoice_pdf_builder.dart';
import 'item_stock_ledger_pdf_builder.dart';
import 'pdf_export/pdf_platform.dart';
import 'statement_pdf_builder.dart';
import 'trial_balance_pdf_builder.dart';

/// Builds a PDF (account statement, item stock ledger, or trial balance,
/// via StatementPdfBuilder/ItemStockLedgerPdfBuilder/
/// TrialBalancePdfBuilder) and lets the customer choose where to save it
/// (native Save-As dialog on every platform — its editable filename field
/// is the "rename before saving" step, no separate custom dialog needed),
/// then opens the saved file automatically.
///
/// The actual PDF layout/render work runs via [compute] — a background
/// isolate on Android/iOS/desktop, a Web Worker on web — instead of on the
/// UI thread directly. Trial Balance in particular has no row limit (every
/// active account company-wide), and building a large `pdf` package table
/// synchronously on the UI thread froze the app long enough to look
/// crashed (an ANR on Android, an unresponsive tab on web); the same risk
/// exists in principle for a very long statement or item ledger, so all
/// three exports are offloaded the same way.
///
/// Web: `FilePicker.saveFile`'s `bytes` triggers a plain browser download —
/// there is no real filesystem to save into or file to auto-open (browser
/// sandbox restriction, not something any app can work around).
///
/// Android/iOS/Windows/macOS/Linux: the plugin writes [bytes] itself once
/// the user picks a destination (SAF-backed on Android,
/// UIDocumentPickerViewController on iOS) — no storage permission needed
/// for this. On desktop, _pickAndSave additionally ensures the saved path
/// ends in .pdf; on Android/iOS the returned path can be a content:// URI
/// or sandboxed reference that dart:io can't safely inspect, so it's
/// trusted as-is (see services/pdf_export/pdf_platform_io.dart).
class PdfExportService {
  Future<void> exportAndOpen(
    BuildContext context,
    AccountStatement statement, {
    required String firmName,
    required String firmPanNo,
    required String firmGstNo,
  }) async {
    final pdfBytes = await _buildPdfBytesWithProgress(
      context,
      _buildStatementPdfBytes,
      _StatementPdfArgs(statement: statement, firmName: firmName, firmPanNo: firmPanNo, firmGstNo: firmGstNo),
    );
    if (pdfBytes == null) return;
    final fileName = '${_sanitize(statement.accountHolder)}_Statement.pdf';

    if (!context.mounted) return;
    await _saveAndOpen(context, fileName, pdfBytes);
  }

  Future<void> exportItemLedgerAndOpen(
    BuildContext context,
    ItemStockLedger ledger, {
    required String itemName,
    required String itemCode,
    required String firmName,
    required DateTime periodFrom,
    required DateTime periodTo,
  }) async {
    final pdfBytes = await _buildPdfBytesWithProgress(
      context,
      _buildItemLedgerPdfBytes,
      _ItemLedgerPdfArgs(
        ledger: ledger,
        itemName: itemName,
        itemCode: itemCode,
        firmName: firmName,
        periodFrom: periodFrom,
        periodTo: periodTo,
      ),
    );
    if (pdfBytes == null) return;
    final fileName = '${_sanitize(itemName)}_Stock_Statement.pdf';

    if (!context.mounted) return;
    await _saveAndOpen(context, fileName, pdfBytes);
  }

  Future<void> exportTrialBalanceAndOpen(
    BuildContext context,
    TrialBalance trialBalance, {
    required String firmName,
    required DateTime periodFrom,
    required DateTime periodTo,
  }) async {
    final pdfBytes = await _buildPdfBytesWithProgress(
      context,
      _buildTrialBalancePdfBytes,
      _TrialBalancePdfArgs(trialBalance: trialBalance, firmName: firmName, periodFrom: periodFrom, periodTo: periodTo),
    );
    if (pdfBytes == null) return;
    final fileName = '${_sanitize(firmName)}_Trial_Balance.pdf';

    if (!context.mounted) return;
    await _saveAndOpen(context, fileName, pdfBytes);
  }

  /// Same-as-print export — reproduces the desktop software's own TAX
  /// INVOICE layout for one bill, see InvoicePdfBuilder.
  Future<void> exportInvoiceAndOpen(
    BuildContext context,
    InvoicePrintData invoiceData,
  ) async {
    final pdfBytes = await _buildPdfBytesWithProgress(
      context,
      _buildInvoicePdfBytes,
      _InvoicePdfArgs(invoiceData: invoiceData),
    );
    if (pdfBytes == null) return;
    final fileName = '${_sanitize(invoiceData.invoice.billNo)}_Invoice.pdf';

    if (!context.mounted) return;
    await _saveAndOpen(context, fileName, pdfBytes);
  }

  /// Same-as-print export — reproduces the desktop software's own CREDIT
  /// NOTE layout for one SCN, see CreditNotePdfBuilder.
  Future<void> exportCreditNoteAndOpen(
    BuildContext context,
    CreditNotePrintData creditNoteData,
  ) async {
    final pdfBytes = await _buildPdfBytesWithProgress(
      context,
      _buildCreditNotePdfBytes,
      _CreditNotePdfArgs(creditNoteData: creditNoteData),
    );
    if (pdfBytes == null) return;
    final fileName = '${_sanitize(creditNoteData.creditNote.billNo)}_Credit_Note.pdf';

    if (!context.mounted) return;
    await _saveAndOpen(context, fileName, pdfBytes);
  }

  /// Shows a blocking "Generating PDF..." dialog while [callback] runs via
  /// [compute] — without this, a large Trial Balance (company-wide, no row
  /// cap) can take long enough to build that the export silently looks like
  /// it did nothing (Windows/Android: still responsive, just no feedback) or
  /// like a frozen tab (web: `compute` has no real background thread there,
  /// see _isolates_web.dart, so the build genuinely runs on the main
  /// thread). Returns null (dialog already closed, error already shown) if
  /// [callback] throws.
  Future<Uint8List?> _buildPdfBytesWithProgress<M>(
    BuildContext context,
    ComputeCallback<M, Uint8List> callback,
    M args,
  ) async {
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Generating PDF...'),
          ],
        ),
      ),
    ));

    try {
      final bytes = await compute(callback, args);
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      return bytes;
    } catch (error) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate the PDF: $error')),
        );
      }
      return null;
    }
  }

  /// Shared save/open flow behind all three exports above: shows the
  /// native Save As dialog (with a storage-permission retry for legacy
  /// Android), then opens the saved file — kept in one place so every PDF
  /// kind stays behaviorally identical.
  Future<void> _saveAndOpen(BuildContext context, String fileName, Uint8List pdfBytes) async {
    String? savedPath;
    try {
      savedPath = await _pickAndSave(fileName, pdfBytes);
    } catch (error) {
      // Legacy Android (<=28) can still reject a direct write with a
      // permission error even though the modern SAF-backed picker
      // normally doesn't need one — ask for it and retry once.
      final granted = await requestStoragePermissionIfNeeded();
      if (!granted) {
        if (context.mounted) await _showPermissionDeniedDialog(context);
        return;
      }
      try {
        savedPath = await _pickAndSave(fileName, pdfBytes);
      } catch (retryError) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not save the PDF: $retryError')),
          );
        }
        return;
      }
    }

    if (savedPath == null) return; // user cancelled the picker
    if (kIsWeb) return; // browser already handled the download

    final openPath = await pathToOpen(savedPath, fileName, pdfBytes);
    await OpenFilex.open(openPath);
  }

  /// Shows the native Save As dialog and returns the resulting path (null
  /// if cancelled or on web, where the browser handles the download
  /// itself) — see [finalizePdfPath] for what happens to that path on
  /// each platform.
  Future<String?> _pickAndSave(String fileName, Uint8List pdfBytes) async {
    final result = await FilePicker.saveFile(
      dialogTitle: 'Save Statement PDF',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: pdfBytes,
    );

    if (result == null || kIsWeb) return result;

    return finalizePdfPath(result, pdfBytes);
  }

  Future<void> _showPermissionDeniedDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Storage Permission Needed'),
        content: const Text(
          'MultiProViewer needs permission to save files to your device. '
          'Please allow storage access in Settings and try again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  String _sanitize(String name) {
    final cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return cleaned.isEmpty ? 'Statement' : cleaned;
  }
}

// Top-level args/functions below — required by `compute`, which spawns a
// background isolate (Web Worker on web) running a top-level or static
// function; an instance method closing over `this` can't be sent there.

class _StatementPdfArgs {
  final AccountStatement statement;
  final String firmName;
  final String firmPanNo;
  final String firmGstNo;

  const _StatementPdfArgs({
    required this.statement,
    required this.firmName,
    required this.firmPanNo,
    required this.firmGstNo,
  });
}

Future<Uint8List> _buildStatementPdfBytes(_StatementPdfArgs args) async {
  final doc = await StatementPdfBuilder().build(
    args.statement,
    firmName: args.firmName,
    firmPanNo: args.firmPanNo,
    firmGstNo: args.firmGstNo,
  );
  return doc.save();
}

class _ItemLedgerPdfArgs {
  final ItemStockLedger ledger;
  final String itemName;
  final String itemCode;
  final String firmName;
  final DateTime periodFrom;
  final DateTime periodTo;

  const _ItemLedgerPdfArgs({
    required this.ledger,
    required this.itemName,
    required this.itemCode,
    required this.firmName,
    required this.periodFrom,
    required this.periodTo,
  });
}

Future<Uint8List> _buildItemLedgerPdfBytes(_ItemLedgerPdfArgs args) async {
  final doc = await ItemStockLedgerPdfBuilder().build(
    args.ledger,
    itemName: args.itemName,
    itemCode: args.itemCode,
    firmName: args.firmName,
    periodFrom: args.periodFrom,
    periodTo: args.periodTo,
  );
  return doc.save();
}

class _TrialBalancePdfArgs {
  final TrialBalance trialBalance;
  final String firmName;
  final DateTime periodFrom;
  final DateTime periodTo;

  const _TrialBalancePdfArgs({
    required this.trialBalance,
    required this.firmName,
    required this.periodFrom,
    required this.periodTo,
  });
}

Future<Uint8List> _buildTrialBalancePdfBytes(_TrialBalancePdfArgs args) async {
  final doc = await TrialBalancePdfBuilder().build(
    args.trialBalance,
    firmName: args.firmName,
    periodFrom: args.periodFrom,
    periodTo: args.periodTo,
  );
  return doc.save();
}

class _InvoicePdfArgs {
  final InvoicePrintData invoiceData;

  const _InvoicePdfArgs({required this.invoiceData});
}

Future<Uint8List> _buildInvoicePdfBytes(_InvoicePdfArgs args) async {
  final doc = await InvoicePdfBuilder().build(args.invoiceData);
  return doc.save();
}

class _CreditNotePdfArgs {
  final CreditNotePrintData creditNoteData;

  const _CreditNotePdfArgs({required this.creditNoteData});
}

Future<Uint8List> _buildCreditNotePdfBytes(_CreditNotePdfArgs args) async {
  final doc = await CreditNotePdfBuilder().build(args.creditNoteData);
  return doc.save();
}
