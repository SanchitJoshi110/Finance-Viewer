import '../models/activation_status.dart';
import '../models/registration_outcome.dart';

/// Registers a new installation and checks its activation status against
/// the `login` table (see api_mysql/). Lets the registration/pending
/// screens be tested with a fake implementation instead of a real MySQL
/// connection.
abstract class ActivationRepository {
  /// Submits the registration form. The backend looks the phone number up
  /// first: a brand-new phone number inserts a new row (not yet active);
  /// the same phone+name as an existing row returns that row's current
  /// status instead of inserting a duplicate (see [RegistrationOutcome]).
  /// Throws [PhoneNumberInUseException] if the phone number belongs to a
  /// different name already.
  Future<RegistrationOutcome> register({
    required String companyName,
    required String contactName,
    required String phone,
  });

  Future<ActivationStatus> checkStatus(int registrationId);
}

/// Thrown by [ActivationRepository.register] when the submitted phone
/// number is already registered under a different name — the form should
/// stay put and show this message rather than proceeding.
class PhoneNumberInUseException implements Exception {
  final String message;
  const PhoneNumberInUseException(this.message);

  @override
  String toString() => message;
}
