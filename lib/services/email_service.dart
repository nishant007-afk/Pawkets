import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/constants/brevo_config.dart';

class EmailService {
  EmailService._();

  /// Sends a 6-digit OTP verification email to the user via Brevo v3 REST API.
  static Future<bool> sendOtpEmail({
    required String toEmail,
    required String recipientName,
    required String otpCode,
  }) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      // In test suites, skip actual network requests
      return true;
    }

    if (!BrevoConfig.isConfigured) {
      debugPrint('BrevoConfig is not configured. Email will not be sent.');
      return false;
    }

    final client = HttpClient();

    try {
      final uri = Uri.parse(BrevoConfig.apiUrl);
      final request = await client.postUrl(uri).timeout(const Duration(seconds: 8));

      // Brevo v3 authentication header
      request.headers.set('api-key', BrevoConfig.apiKey);
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('Accept', 'application/json');

      final safeName = recipientName.trim().isNotEmpty ? recipientName.trim() : 'Adventurer';

      final htmlBody = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Pawkets Verification Code</title>
  <style>
    body { margin: 0; padding: 0; background-color: #0F172A; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; }
    .container { max-width: 520px; margin: 40px auto; background-color: #1E293B; border-radius: 16px; border: 1px solid #334155; padding: 36px; box-shadow: 0 10px 25px rgba(0,0,0,0.5); }
    .logo { text-align: center; margin-bottom: 24px; }
    .title { font-size: 22px; font-weight: 800; color: #FFFFFF; text-align: center; margin: 0 0 8px 0; }
    .subtitle { font-size: 14px; color: #94A3B8; text-align: center; margin: 0 0 28px 0; line-height: 1.5; }
    .code-box { background: linear-gradient(135deg, #059669, #10B981); border-radius: 12px; padding: 20px; text-align: center; margin: 0 0 28px 0; box-shadow: 0 4px 15px rgba(16, 185, 129, 0.35); }
    .code { font-size: 36px; font-weight: 900; letter-spacing: 8px; color: #FFFFFF; font-family: monospace; }
    .instructions { font-size: 13px; color: #94A3B8; line-height: 1.6; margin: 0 0 24px 0; }
    .footer { border-top: 1px solid #334155; padding-top: 20px; text-align: center; font-size: 12px; color: #64748B; line-height: 1.5; }
  </style>
</head>
<body>
  <div class="container">
    <div class="logo">
      <div style="display:inline-block; width:48px; height:48px; background-color:#10B981; border-radius:12px; line-height:48px; font-weight:900; color:#FFFFFF; font-size:24px;">P</div>
    </div>
    <h1 class="title">Welcome, $safeName!</h1>
    <p class="subtitle">Enter the 6-digit verification code below to activate your Pawkets adventure and sync your companions across devices.</p>
    <div class="code-box">
      <div class="code">$otpCode</div>
    </div>
    <p class="instructions">
      This code will expire in <strong>10 minutes</strong>. If you did not create a Pawkets account, you can safely disregard this message.
    </p>
    <div class="footer">
      Pawkets Companion: Daily Habit Mastery<br>
      Protect your streak and evolve your companions.
    </div>
  </div>
</body>
</html>
''';

      final payload = jsonEncode({
        'sender': {
          'name': BrevoConfig.senderName,
          'email': BrevoConfig.senderEmail,
        },
        'to': [
          {
            'email': toEmail.trim().toLowerCase(),
            'name': safeName,
          }
        ],
        'subject': 'Your Pawkets Verification Code: $otpCode',
        'htmlContent': htmlBody,
      });

      request.write(payload);
      final response = await request.close().timeout(const Duration(seconds: 8));

      final responseBody = await response.transform(utf8.decoder).join();
      client.close();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('Brevo OTP sent successfully to $toEmail: $responseBody');
        return true;
      } else {
        debugPrint('Brevo API error (${response.statusCode}): $responseBody');
        return false;
      }
    } catch (e) {
      debugPrint('Failed to send OTP email via Brevo: $e');
      client.close();
      return false;
    }
  }
}
