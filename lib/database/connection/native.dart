import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Native backend (Android/iOS/macOS/Windows/Linux): a real SQLite file
/// in the app's documents directory, opened on a background isolate.
QueryExecutor connect() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'multiproviewer_cache.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
