import 'dart:typed_data';

import 'pdf_platform_web.dart' if (dart.library.io) 'pdf_platform_io.dart' as impl;

/// Finalizes the saved PDF's path (ensuring it ends in .pdf on desktop,
/// where the path is a real, inspectable filesystem path; trusted as-is
/// on Android/iOS, where it can be a content:// URI or sandboxed
/// reference dart:io can't safely touch) — see pdf_platform_io.dart.
Future<String> finalizePdfPath(String originalPath, Uint8List bytes) => impl.finalizePdfPath(originalPath, bytes);

/// Requests the legacy Android (<=28) storage permission if needed;
/// a no-op returning true on every other platform.
Future<bool> requestStoragePermissionIfNeeded() => impl.requestStoragePermissionIfNeeded();

/// The path to actually open (see pdf_platform_io.dart) — may differ from
/// [savedPath] on Android/iOS, where the saved path can be a sandboxed
/// reference OpenFilex can't open directly.
Future<String> pathToOpen(String savedPath, String fileName, Uint8List bytes) =>
    impl.pathToOpen(savedPath, fileName, bytes);
