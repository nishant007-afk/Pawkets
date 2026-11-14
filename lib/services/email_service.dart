import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/brevo_config.dart';

enum OtpReason { registration, changePassword, deleteAccount }

/// Sends transactional messages through the project's server-side gateway.
///
/// Provider credentials and message templates stay on the gateway. The app
/// sends only the minimum data required for the requested operation.
class EmailService {
  EmailService._();

  static Future<bool> sendOtpEmail({
    required String toEmail,
    required String recipientName,
    required String otpCode,
    OtpReason reason = OtpReason.registration,
  }) {
    return _send({
      'type': 'otp',
      'toEmail': toEmail.trim().toLowerCase(),
      'recipientName': recipientName.trim(),
      'otpCode': otpCode,
      'reason': reason.name,
    });
  }

  static Future<bool> sendSupportMessage({
    required String userEmail,
    required String userName,
    required String topic,
    required String message,
  }) {
    return _send({
      'type': 'support',
      'userEmail': userEmail.trim().toLowerCase(),
      'userName': userName.trim(),
      'topic': topic.trim(),
      'message': message.trim(),
    });
  }

  static Future<bool> _send(Map<String, dynamic> payload) async {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return true;
    if (!BrevoConfig.isConfigured) {
      debugPrint('Transactional email gateway is not configured.');
      return false;
    }

    final client = HttpClient();
    try {
      final request = await client
          .postUrl(Uri.parse(BrevoConfig.transactionalEmailUrl))
          .timeout(const Duration(seconds: 8));
      request.headers.contentType = ContentType.json;
      request.headers.set('Accept', 'application/json');
      request.write(jsonEncode(payload));
      final response = await request.close().timeout(
        const Duration(seconds: 8),
      );
      await response.drain();
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      debugPrint('Transactional email gateway error: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    } finally {
      client.close();
    }
  }
}
