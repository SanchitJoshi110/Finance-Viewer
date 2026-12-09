/// Result of submitting the registration form (see
/// api_mysql/register.php). [existing] is true when this phone number
/// was already registered under the same name — in that case no new row
/// was inserted, and [isActive]/[ip] reflect that pre-existing row's
/// current status (letting an already-activated customer who reinstalled
/// the app skip straight back in instead of waiting for review again).
class RegistrationOutcome {
  final int id;
  final bool existing;
  final bool isActive;
  final String? ip;

  const RegistrationOutcome({
    required this.id,
    required this.existing,
    required this.isActive,
    this.ip,
  });
}
