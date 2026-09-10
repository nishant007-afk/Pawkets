import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../core/constants/brevo_config.dart';

enum OtpReason {
  registration,
  changePassword,
  deleteAccount,
}

class EmailService {
  EmailService._();

  /// Sends a tailored 6-digit OTP verification email to the user via Brevo v3 REST API.
  static Future<bool> sendOtpEmail({
    required String toEmail,
    required String recipientName,
    required String otpCode,
    OtpReason reason = OtpReason.registration,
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

      String subject;
      String headline;
      String description;
      String bannerColor;
      String securityNote;

      switch (reason) {
        case OtpReason.registration:
          subject = 'Your Pawkets Verification Code: $otpCode';
          headline = 'Welcome to Pawkets, $safeName!';
          description = 'Enter the 6-digit verification code below to verify your email address and activate your companion sanctuary.';
          bannerColor = 'linear-gradient(135deg, #059669 0%, #10B981 100%)';
          securityNote = 'If you did not initiate this account registration, you can safely ignore this email.';
          break;
        case OtpReason.changePassword:
          subject = 'Password Reset Code: $otpCode';
          headline = 'Password Change Request';
          description = 'We received a request to update the password for your Pawkets account ($toEmail). Enter this code to proceed.';
          bannerColor = 'linear-gradient(135deg, #2563EB 0%, #3B82F6 100%)';
          securityNote = 'If you did not request a password change, please secure your account immediately.';
          break;
        case OtpReason.deleteAccount:
          subject = 'CRITICAL: Account Deletion Code $otpCode';
          headline = 'Confirm Permanent Account Deletion';
          description = 'You have requested to permanently delete your Pawkets account. All habits, pet companions, and streak records will be erased.';
          bannerColor = 'linear-gradient(135deg, #DC2626 0%, #EF4444 100%)';
          securityNote = 'This action cannot be reversed. If you did not request this deletion, change your password immediately.';
          break;
      }

      final htmlBody = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$subject</title>
  <style>
    body {
      margin: 0;
      padding: 0;
      background-color: #0F172A;
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
      color: #E2E8F0;
    }
    .email-wrapper {
      width: 100%;
      background-color: #0F172A;
      padding: 40px 16px;
      box-sizing: border-box;
    }
    .card {
      max-width: 520px;
      margin: 0 auto;
      background-color: #1E293B;
      border-radius: 18px;
      border: 1px solid #334155;
      padding: 40px 32px;
      box-shadow: 0 20px 40px rgba(0, 0, 0, 0.45);
    }
    .brand-header {
      text-align: center;
      margin-bottom: 28px;
    }
    .brand-logo {
      display: inline-block;
      width: 64px;
      height: 64px;
      border-radius: 16px;
      overflow: hidden;
    }
    .brand-logo img {
      width: 64px;
      height: 64px;
      display: block;
      border-radius: 16px;
    }
    .brand-name {
      margin-top: 10px;
      font-size: 19px;
      font-weight: 900;
      letter-spacing: 0.5px;
      color: #FFFFFF;
    }
    .headline {
      font-size: 21px;
      font-weight: 800;
      color: #F8FAFC;
      text-align: center;
      margin: 0 0 12px 0;
    }
    .description {
      font-size: 14px;
      color: #94A3B8;
      text-align: center;
      margin: 0 0 32px 0;
      line-height: 1.6;
    }
    .otp-container {
      background: $bannerColor;
      border-radius: 14px;
      padding: 24px;
      text-align: center;
      margin: 0 0 32px 0;
      box-shadow: 0 8px 24px rgba(0, 0, 0, 0.25);
    }
    .otp-code {
      font-size: 38px;
      font-weight: 900;
      letter-spacing: 10px;
      color: #FFFFFF;
      font-family: 'SFMono-Regular', Consolas, 'Liberation Mono', Menlo, monospace;
      margin-left: 10px;
    }
    .expiry-text {
      font-size: 12px;
      color: #F1F5F9;
      font-weight: 600;
      margin-top: 8px;
      letter-spacing: 0.5px;
    }
    .security-callout {
      background-color: #0F172A;
      border-radius: 10px;
      border-left: 4px solid #F59E0B;
      padding: 14px 16px;
      font-size: 12.5px;
      color: #CBD5E1;
      line-height: 1.5;
      margin-bottom: 30px;
    }
    .divider {
      border: 0;
      height: 1px;
      background-color: #334155;
      margin: 28px 0;
    }
    .footer {
      text-align: center;
      font-size: 12px;
      color: #64748B;
      line-height: 1.6;
    }
  </style>
</head>
<body>
  <div class="email-wrapper">
    <div class="card">
      <div class="brand-header">
        <div class="brand-logo"><img src="data:image/png;base64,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" alt="Pawkets" /></div>
        <div class="brand-name">PAWKETS</div>
      </div>
      <h1 class="headline">$headline</h1>
      <p class="description">$description</p>
      <div class="otp-container">
        <div class="otp-code">$otpCode</div>
        <div class="expiry-text">VALID FOR 10 MINUTES</div>
      </div>
      <div class="security-callout">
        <strong>Security Notice:</strong> $securityNote
      </div>
      <hr class="divider">
      <div class="footer">
        Pawkets Companion: Daily Habit Mastery<br>
        This is an automated security verification email. Please do not reply directly.
      </div>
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
        'subject': subject,
        'htmlContent': htmlBody,
      });

      request.write(payload);
      final response = await request.close().timeout(const Duration(seconds: 8));

      final responseBody = await response.transform(utf8.decoder).join();
      client.close();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        debugPrint('Brevo OTP email ($reason) sent successfully to $toEmail: $responseBody');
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

