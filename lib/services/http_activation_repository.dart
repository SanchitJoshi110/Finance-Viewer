import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/activation_status.dart';
import '../models/registration_outcome.dart';
import 'activation_repository.dart';
import 'device_id_provider.dart';

/// Talks to the registration/activation API (api_mysql/) over HTTP.
class HttpActivationRepository implements ActivationRepository {
  @override
  Future<RegistrationOutcome> register({
    required String companyName,
    required String contactName,
    required String phone,
  }) async {
    final deviceId = await DeviceIdProvider.getDeviceId();
    final platform = DeviceIdProvider.getPlatformLabel();

    final uri = Uri.parse('${ApiConfig.mysqlApiBaseUrl}/register.php');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'compName': companyName,
            'userName': contactName,
            'phone': phone,
            'deviceId': deviceId,
            'platform': platform,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 409) {
      throw PhoneNumberInUseException(
        body['error'] as String? ?? 'This phone number is already registered under a different name.',
      );
    }
    if (response.statusCode != 200 || body.containsKey('error')) {
      throw Exception(body['error'] as String? ?? 'Failed to register (HTTP ${response.statusCode})');
    }

    return RegistrationOutcome(
      id: (body['id'] as num).toInt(),
      existing: body['existing'] as bool? ?? false,
      isActive: body['isActive'] as bool? ?? false,
      ip: body['ip'] as String?,
    );
  }

  @override
  Future<ActivationStatus> checkStatus(int registrationId) async {
    final deviceId = await DeviceIdProvider.getDeviceId();

    final uri = Uri.parse('${ApiConfig.mysqlApiBaseUrl}/check_status.php').replace(
      queryParameters: {'id': '$registrationId', 'deviceId': deviceId},
    );
    final response = await http.get(uri).timeout(const Duration(seconds: 15));

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 || body.containsKey('error')) {
      throw Exception(body['error'] as String? ?? 'Failed to check status (HTTP ${response.statusCode})');
    }

    return ActivationStatus(
      isActive: body['isActive'] as bool? ?? false,
      ip: body['ip'] as String?,
      deviceMismatch: body['deviceMismatch'] as bool? ?? false,
      username: body['username'] as String?,
      isAgent: body['isAgent'] as bool? ?? false,
      phone: body['phone'] as String?,
      activationDate: _parseDate(body['activationDate']),
      expiryDate: _parseDate(body['expiryDate']),
    );
  }

  DateTime? _parseDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}
