import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import '../config/api_config.dart';
import '../models/app_update_info.dart';

/// Checks the server's version.json against the installed app's own
/// versionCode (the pubspec `+N` build number) on every cold start —
/// Android only, since iOS forbids self-updating apps entirely and the
/// web build always serves the latest version on reload anyway.
///
/// Fails open on any network error: an unreachable update server should
/// never block a customer from using an otherwise-working app.
class AppUpdateRepository {
  Future<AppUpdateInfo?> checkForUpdate() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;

    try {
      final response = await http
          .get(Uri.parse(ApiConfig.updateVersionUrl))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final info = AppUpdateInfo.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      final packageInfo = await PackageInfo.fromPlatform();
      final installedVersionCode = int.tryParse(packageInfo.buildNumber) ?? 0;

      return info.versionCode > installedVersionCode ? info : null;
    } catch (_) {
      return null;
    }
  }
}
