import 'package:flutter/material.dart';

/// Shared "No Internet Connection" popup shown whenever a live fetch from
/// the backend (PHP API or, if reverted, the direct SQL Server socket)
/// fails — financial years, accounts, statements, or a manual
/// pull-to-refresh. "View Details" shows the raw exception text so the
/// developer can diagnose the real cause without needing device logs.
Future<void> showConnectionErrorDialog(BuildContext context, Object error) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('No Internet Connection'),
      content: const Text(
        'Could not reach the server. Please check your internet connection and try again.',
      ),
      actions: [
        TextButton(
          onPressed: () => _showErrorDetails(context, error),
          child: const Text('View Details'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void _showErrorDetails(BuildContext context, Object error) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Error Details'),
      content: SingleChildScrollView(child: SelectableText(error.toString())),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
