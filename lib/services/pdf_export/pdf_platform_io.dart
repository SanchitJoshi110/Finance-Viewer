import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Native (Windows/macOS/Linux/Android/iOS) implementation — see
/// pdf_platform.dart for the conditional-import wrapper that picks this
/// over pdf_platform_web.dart.
///
/// On Android/iOS, FilePicker.saveFile already wrote [originalPath] itself
/// (bytes was provided), and that path can be a content:// URI or a
/// sandboxed reference that dart:io's File cannot safely inspect or
/// rename — trying to do so throws, which previously got misread as a
/// storage-permission failure even though the file had already saved
/// correctly. So on mobile this just trusts the plugin and returns the
/// path as-is, no dart:io touching it at all.
///
/// On Windows/macOS/Linux, [originalPath] is a real filesystem path:
/// finalizes it to end in .pdf (renaming into place if the user replaced
/// the whole suggested filename in the save dialog, dropping the
/// extension) and double-checks the plugin actually wrote it, writing it
/// manually if not, as a defensive fallback.
Future<String> finalizePdfPath(String originalPath, Uint8List bytes) async {
  if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
    return originalPath;
  }

  final finalPath = originalPath.toLowerCase().endsWith('.pdf') ? originalPath : '$originalPath.pdf';
  final originalFile = File(originalPath);

  if (originalPath == finalPath) {
    if (!await originalFile.exists() || await originalFile.length() != bytes.length) {
      await originalFile.writeAsBytes(bytes);
    }
    return finalPath;
  }

  if (await originalFile.exists() && await originalFile.length() == bytes.length) {
    await originalFile.rename(finalPath);
  } else {
    await File(finalPath).writeAsBytes(bytes);
  }
  return finalPath;
}

/// Only Android has a legacy (<=28) storage-permission edge case for a
/// direct file write; every other native platform needs nothing here.
Future<bool> requestStoragePermissionIfNeeded() async {
  if (!Platform.isAndroid) return true;
  final status = await Permission.storage.request();
  return status.isGranted;
}

/// The path to hand to OpenFilex.open — NOT necessarily [savedPath].
///
/// On Android, the user picked the save destination via SAF (Storage
/// Access Framework), so [savedPath] is typically a content:// URI.
/// OpenFilex's Android side builds a java.io.File from the path it's
/// given and checks File.exists() on it — a content:// URI is not a
/// filesystem path, so that check silently fails and the file never
/// opens (no exception, no error shown — just nothing happens). iOS's
/// UIDocumentPickerViewController result can be similarly sandboxed.
/// So on Android/iOS, write a second copy to the app's own temp
/// directory (a real, always-openable path) and open that instead —
/// the user's chosen save destination is untouched either way.
/// Windows/macOS/Linux already get a real filesystem path back from
/// finalizePdfPath, so [savedPath] is used as-is.
Future<String> pathToOpen(String savedPath, String fileName, Uint8List bytes) async {
  if (!Platform.isAndroid && !Platform.isIOS) return savedPath;

  final tempDir = await getTemporaryDirectory();
  final tempFile = File('${tempDir.path}/$fileName');
  await tempFile.writeAsBytes(bytes);
  return tempFile.path;
}
