import 'package:shared_preferences/shared_preferences.dart';

/// Persists this installation's registration/activation state across
/// launches — see docs/project_file_index.txt for the full flow. Backed
/// by SharedPreferences (works identically on Windows/Android/iOS/web).
///
/// [sqlServerHost] is a device-wide constant once set (this installation
/// is permanently pointed at one customer's SQL Server) — read directly
/// by SqlServerClient/the Http*Repository classes, not threaded through
/// every repository/screen call site the way the per-request
/// `databaseName` is.
class DeviceActivationStore {
  DeviceActivationStore._();
  static final DeviceActivationStore instance = DeviceActivationStore._();

  static const _registrationIdKey = 'registration_id';
  static const _isActiveKey = 'is_active';
  static const _sqlServerHostKey = 'sql_server_host';
  static const _webFallbackDeviceIdKey = 'web_fallback_device_id';
  static const _deviceMismatchKey = 'device_mismatch';
  static const _contactNameKey = 'contact_name';
  static const _companyNameKey = 'reg_company_name';
  static const _phoneKey = 'reg_phone';
  static const _isAgentKey = 'is_agent';
  static const _activationDateKey = 'activation_date';
  static const _expiryDateKey = 'expiry_date';

  SharedPreferences? _prefs;

  /// Must be awaited once at app startup (see AppLauncher in main.dart)
  /// before reading any of the getters below.
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _prefsOrThrow {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('DeviceActivationStore.load() must be awaited before use.');
    }
    return prefs;
  }

  int? get registrationId => _prefsOrThrow.getInt(_registrationIdKey);

  Future<void> setRegistrationId(int id) => _prefsOrThrow.setInt(_registrationIdKey, id);

  bool get isActive => _prefsOrThrow.getBool(_isActiveKey) ?? false;

  String? get sqlServerHost => _prefsOrThrow.getString(_sqlServerHostKey);

  /// Same as [sqlServerHost], but throws instead of returning null — for
  /// call sites (SqlServerClient, the Http*Repository classes) that can
  /// only ever run once this installation is activated and a host exists.
  String get sqlServerHostOrThrow {
    final host = sqlServerHost;
    if (host == null) {
      throw StateError('No SQL Server host assigned yet — this installation is not activated.');
    }
    return host;
  }

  /// Called once the pending-activation check confirms IsActive=1 with a
  /// real IP — persists both together so the app never needs to check
  /// again on future launches. Clears any prior [deviceMismatch] flag —
  /// a fresh activation means this device is authorized again.
  Future<void> setActivated(String sqlServerHost) async {
    await _prefsOrThrow.setBool(_isActiveKey, true);
    await _prefsOrThrow.setString(_sqlServerHostKey, sqlServerHost);
    await _prefsOrThrow.setBool(_deviceMismatchKey, false);
  }

  /// Called when a re-check (see SplashScreen) finds this installation has
  /// been deactivated server-side. Leaves [sqlServerHost] untouched — its
  /// presence is how AppLauncher tells "never activated" apart from "was
  /// activated, now revoked" without a separate persisted flag.
  /// [deviceMismatch] distinguishes "this row now belongs to a different
  /// device" from a normal admin deactivation, persisted so a cold
  /// AppLauncher launch (not just the live SplashScreen check that first
  /// discovered it) shows the right copy.
  Future<void> setDeactivated({bool deviceMismatch = false}) async {
    await _prefsOrThrow.setBool(_isActiveKey, false);
    await _prefsOrThrow.setBool(_deviceMismatchKey, deviceMismatch);
  }

  bool get deviceMismatch => _prefsOrThrow.getBool(_deviceMismatchKey) ?? false;

  /// Only used on platforms with no real OS-level device ID (web — see
  /// device_id_provider.dart). Explicitly weaker than a real device ID:
  /// resettable by clearing browser storage/private browsing.
  String? get webFallbackDeviceId => _prefsOrThrow.getString(_webFallbackDeviceIdKey);

  Future<void> setWebFallbackDeviceId(String id) => _prefsOrThrow.setString(_webFallbackDeviceIdKey, id);

  /// The contact name on this installation's `login` row (Username
  /// column) — set right after registering (the user just typed it) and
  /// refreshed on every SplashScreen/PendingActivationScreen re-check
  /// (check_status.php always returns it). Used to greet the customer by
  /// name on FirmSelectionScreen.
  String? get contactName => _prefsOrThrow.getString(_contactNameKey);

  Future<void> setContactName(String name) => _prefsOrThrow.setString(_contactNameKey, name);

  /// The company name and phone number typed into WelcomeRegistrationScreen
  /// at first registration — saved so that screen can pre-fill itself when
  /// reused as a "login" screen after logout (MainMenuScreen), letting the
  /// customer re-enter without retyping their details from scratch.
  String? get companyName => _prefsOrThrow.getString(_companyNameKey);

  Future<void> setCompanyName(String name) => _prefsOrThrow.setString(_companyNameKey, name);

  String? get phone => _prefsOrThrow.getString(_phoneKey);

  Future<void> setPhone(String phone) => _prefsOrThrow.setString(_phoneKey, phone);

  /// Whether this installation is an "Agent" device (see api_mysql's
  /// Agent field / admin_tool's "Agent Wise" toggle) — refreshed on every
  /// SplashScreen re-check (check_status.php always returns it), same as
  /// [contactName]. See ActivationStatus.isAgent for what this changes.
  bool get isAgent => _prefsOrThrow.getBool(_isAgentKey) ?? false;

  Future<void> setIsAgent(bool isAgent) => _prefsOrThrow.setBool(_isAgentKey, isAgent);

  /// This registration's 365-day subscription window (see
  /// ActivationStatus.activationDate/expiryDate) — refreshed on every
  /// SplashScreen re-check, same as [isAgent]/[contactName]. Stored as an
  /// ISO-8601 string; null until the first successful check_status.php
  /// call after this field existed server-side.
  DateTime? get activationDate {
    final raw = _prefsOrThrow.getString(_activationDateKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  DateTime? get expiryDate {
    final raw = _prefsOrThrow.getString(_expiryDateKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> setSubscriptionWindow({DateTime? activationDate, DateTime? expiryDate}) async {
    if (activationDate != null) {
      await _prefsOrThrow.setString(_activationDateKey, activationDate.toIso8601String());
    }
    if (expiryDate != null) {
      await _prefsOrThrow.setString(_expiryDateKey, expiryDate.toIso8601String());
    }
  }
}
