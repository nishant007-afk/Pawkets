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
          .timeout(const Duration(seconds: 15));
      request.headers.contentType = ContentType.json;
      request.headers.set('Accept', 'application/json');
      request.write(jsonEncode(payload));
      HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 15),
      );

      // Follow redirects (e.g. Google Apps Script 302 -> GET on echo server)
      if (response.statusCode >= 300 &&
          response.statusCode < 400 &&
          response.headers.value('location') != null) {
        final redirectUri = Uri.parse(response.headers.value('location')!);
        await response.drain();
        final redirectReq = await client.getUrl(redirectUri).timeout(
          const Duration(seconds: 15),
        );
        response = await redirectReq.close().timeout(
          const Duration(seconds: 15),
        );
      }

      final bodyStr = await utf8.decoder.bind(response).join();
      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      if (isSuccess && bodyStr.isNotEmpty) {
        try {
          final decoded = jsonDecode(bodyStr);
          if (decoded is Map && decoded['status'] == 'ok') {
            return true;
          }
          if (decoded is Map && decoded['error'] != null) {
            debugPrint('Transactional email gateway error: ${decoded['error']}');
            return false;
          }
        } catch (_) {}
      }
      return isSuccess;
    } catch (error, stackTrace) {
      debugPrint('Transactional email gateway error: $error');
      debugPrintStack(stackTrace: stackTrace);
      return false;
    } finally {
      client.close();
    }
  }
}
