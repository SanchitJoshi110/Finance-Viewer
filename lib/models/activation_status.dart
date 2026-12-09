/// Result of checking an installation's activation status against the
/// `login` table (see api_mysql/check_status.php). [ip] is only ever
/// non-null when [isActive] is true — the onboarding team sets IsActive
/// and IP together once a customer's SQL Server has been provisioned.
///
/// [deviceMismatch] is true when this row belongs to a different device
/// than the one asking (see DeviceIdProvider/register.php's per-device
/// rows) — distinct from a normal deactivation, so the app can show a
/// different message.
///
/// [username] is the contact name on this row (always returned when the
/// row exists) — persisted locally so FirmSelectionScreen can greet the
/// customer by name.
class ActivationStatus {
  final bool isActive;
  final String? ip;
  final bool deviceMismatch;
  final String? username;

  /// Whether this device is an "Agent" installation (see api_mysql's
  /// Agent field / admin_tool's "Agent Wise" toggle) — restricts which
  /// AccountMaster rows this device can see. Once a company is selected,
  /// MainMenuScreen resolves this device's own AccountID (via
  /// AgentAccountRepository, matching the registered phone number
  /// against AccountMaster.MobileNo1) and threads it through to every
  /// AccountMaster-backed screen as an AgentID filter.
  final bool isAgent;

  /// This registration's own phone number, echoed back so a device that
  /// somehow never persisted one locally (e.g. it predates
  /// DeviceActivationStore.setPhone being called at registration) can
  /// self-heal on the next cold-start check, the same way [username]
  /// already does — see SplashScreen.
  final String? phone;

  /// This registration's 365-day subscription window (see
  /// api_mysql/migrations/2026-09-07_add_activation_expiry_dates.sql and
  /// admin_set_status.php, which stamps both when an admin activates a
  /// device) — only ever non-null when [isActive] is true, same
  /// convention as [ip]. Powers the User Account screen's subscription
  /// card (real dates, not estimated).
  final DateTime? activationDate;
  final DateTime? expiryDate;

  const ActivationStatus({
    required this.isActive,
    this.ip,
    this.deviceMismatch = false,
    this.username,
    this.isAgent = false,
    this.phone,
    this.activationDate,
    this.expiryDate,
  });
}
