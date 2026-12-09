import 'dart:math';
import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'device_activation_store.dart';

/// Real, OS-level device identifiers behind one common function — every
/// other layer (register.php, check_status.php, admin_tool) just sees a
/// plain `deviceId` string, with no platform branching outside this file.
///
///   - Android: ANDROID_ID via the `android_id` package (device_info_plus
///     stopped exposing this itself in 4.0 — it's always null there now).
///   - iOS: `identifierForVendor` via device_info_plus.
///   - Windows: a registry-backed machine GUID via device_info_plus.
///   - Everything else (web, macOS, Linux): no real device-level ID is
///     available (web specifically: browsers deliberately don't expose
///     one to any site, for privacy — not an implementation gap). Falls
///     back to a random ID generated once and persisted via
///     DeviceActivationStore, explicitly weaker than the other three
///     (resettable by clearing browser storage) but the best available
///     option there.
class DeviceIdProvider {
  DeviceIdProvider._();

  static final _deviceInfo = DeviceInfoPlugin();

  static Future<String> getDeviceId() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final id = await const AndroidId().getId();
      if (id != null && id.isNotEmpty) return id;
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final info = await _deviceInfo.iosInfo;
      final id = info.identifierForVendor;
      if (id != null && id.isNotEmpty) return id;
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      final info = await _deviceInfo.windowsInfo;
      if (info.deviceId.isNotEmpty) return info.deviceId;
    }

    return _webFallbackDeviceId();
  }

  /// `"Android"` / `"iOS"` / `"Windows"` / `"Web"` — display-only, shown
  /// in admin_tool so the team can see which kind of device each row
  /// belongs to. Nothing in the activation logic depends on this value.
  static String getPlatformLabel() {
    if (kIsWeb) return 'Web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'Android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'Windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'Linux';
      case TargetPlatform.fuchsia:
        return 'Fuchsia';
    }
  }

  static Future<String> _webFallbackDeviceId() async {
    final store = DeviceActivationStore.instance;
    final existing = store.webFallbackDeviceId;
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final id = List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
    await store.setWebFallbackDeviceId(id);
    return id;
  }
}
