import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';

/// Web backend: a WebAssembly build of SQLite backed by OPFS (preferred)
/// or IndexedDB, run in a worker. Requires sqlite3.wasm and
/// drift_worker.js to be present under web/ — generate them with:
///   dart run drift_dev make-web-assets
/// before building/serving the web target.
QueryExecutor connect() {
  return LazyDatabase(() async {
    final result = await WasmDatabase.open(
      databaseName: 'multiproviewer_cache',
      sqlite3Uri: Uri.parse('sqlite3.wasm'),
      driftWorkerUri: Uri.parse('drift_worker.js'),
    );
    return result.resolvedExecutor;
  });
}
