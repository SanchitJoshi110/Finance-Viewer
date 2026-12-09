/// A pending Android release, as published in the server's version.json —
/// see AppUpdateRepository.
class AppUpdateInfo {
  final int versionCode;
  final String versionName;
  final String apkUrl;
  final String? notes;

  const AppUpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.apkUrl,
    this.notes,
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    return AppUpdateInfo(
      versionCode: json['versionCode'] as int,
      versionName: json['versionName'] as String,
      apkUrl: json['apkUrl'] as String,
      notes: json['notes'] as String?,
    );
  }
}
