import 'dart:typed_data';

/// Web stub — see pdf_platform.dart. Never actually reached on web (the
/// caller returns right after FilePicker.saveFile triggers the browser
/// download, before this would be invoked), but it must exist with a
/// matching signature for the conditional import to resolve.
Future<String> finalizePdfPath(String originalPath, Uint8List bytes) async => originalPath;

Future<bool> requestStoragePermissionIfNeeded() async => true;

Future<String> pathToOpen(String savedPath, String fileName, Uint8List bytes) async => savedPath;
