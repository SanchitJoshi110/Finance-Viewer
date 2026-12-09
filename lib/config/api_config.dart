// import 'dart:io' show Platform;
// import 'package:flutter/foundation.dart' show kIsWeb;

/// Base URLs for the PHP API layer — split across two different hosts:
///   - api_sqlserver/ (SQL Server business data — firms, financial
///     years, accounts, statements) needs the SQL Server ODBC driver,
///     which GoDaddy's Linux hosting doesn't have — moved to a separate
///     IIS/Windows host that does.
///   - api_mysql/ (registration/activation — MySQL only) stays on the
///     original GoDaddy host, unaffected by the ODBC driver issue.
///
/// To switch back to a local dev PHP server instead, uncomment the
/// imports above, the dev-machine constants and _appRunsOnDevMachine
/// getter below, and the commented dev getters, then comment out the
/// production ones — see git history for the exact dev-mode logic (LAN
/// IP for Android/iOS, since they're always a separate physical device
/// from the dev machine, vs. "localhost" for desktop/web).
class ApiConfig {
  ApiConfig._();

  // Local dev server — switch back to this (see baseUrl/mysqlApiBaseUrl
  // below) when testing against the dev machine's own PHP server instead
  // of production.
  // static const String _devMachineLanIp = '192.168.137.1';
  // static const int _port = 8080;
  // static bool get _appRunsOnDevMachine => kIsWeb || (!Platform.isAndroid && !Platform.isIOS);
  // static String get _devServerRoot {
  //   final host = _appRunsOnDevMachine ? 'localhost' : _devMachineLanIp;
  //   return 'http://$host:$_port';
  // }
  // static String get baseUrl => '$_devServerRoot/api_sqlserver';
  // static String get mysqlApiBaseUrl => '$_devServerRoot/api_mysql';

  /// api_sqlserver/ — IIS/Windows host (has the SQL Server ODBC driver).
  /// Bare domain, not "www." — the www host now 301-redirects to this
  /// bare one (a side effect of the Plesk SSL certificate work on this
  /// domain), and a cross-origin redirect inside a browser fetch() call
  /// fails CORS with an opaque "Load failed" error on web specifically
  /// (native Android/iOS isn't subject to CORS, so this only showed up
  /// on web). Pointing straight at the redirect's destination avoids
  /// the redirect — and therefore the CORS problem — entirely.
  static String get baseUrl => 'http://multiprosoftware.net/upgrade/api_sqlserver';

  /// api_mysql/ — GoDaddy host (registration/activation, MySQL only).
  static String get mysqlApiBaseUrl => 'http://www.multiprosoftware.in/api_mysql';

  /// Android in-app update check — a version.json (see AppUpdateRepository)
  /// and the release APK itself, uploaded manually alongside the web build
  /// in the same GoDaddy folder.
  static String get updateVersionUrl => 'http://www.multiprosoftware.in/multiproviewer/updates/version.json';
}
