import 'package:drift/drift.dart';

import 'unsupported.dart' if (dart.library.io) 'native.dart' if (dart.library.js_interop) 'web.dart' as impl;

/// Opens the platform-appropriate drift connection: native sqlite3 (via
/// sqlite3_flutter_libs) on Android/iOS/desktop, wasm+IndexedDB/OPFS on
/// web. See connection/native.dart and connection/web.dart.
QueryExecutor openConnection() => impl.connect();
