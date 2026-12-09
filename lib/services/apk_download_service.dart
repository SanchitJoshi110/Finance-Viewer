import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Downloads the update APK to the app's own cache directory, streamed
/// (not loaded fully into memory — a release APK runs tens of MB) with
/// progress reported as it arrives. The destination is covered by
/// open_filex's own bundled FileProvider (see its filepaths.xml, which
/// includes cache-path), so ApkInstaller can hand this path straight to
/// OpenFilex.open without any extra provider setup in this app.
class ApkDownloadService {
  Future<File> download(String url, {required void Function(double progress) onProgress}) async {
    final request = http.Request('GET', Uri.parse(url));
    final response = await http.Client().send(request);
    if (response.statusCode != 200) {
      throw Exception('Update download failed (HTTP ${response.statusCode})');
    }

    final total = response.contentLength ?? 0;
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/multiproviewer_update.apk');
    final sink = file.openWrite();

    var received = 0;
    await response.stream.map((chunk) {
      received += chunk.length;
      if (total > 0) onProgress(received / total);
      return chunk;
    }).pipe(sink);
    await sink.close();

    return file;
  }
}
