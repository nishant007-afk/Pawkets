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
      width: 56px;
      height: 56px;
      background: linear-gradient(135deg, #10B981, #059669);
      border-radius: 14px;
      text-align: center;
      line-height: 56px;
      color: #FFFFFF;
      font-size: 28px;
      font-weight: 900;
      box-shadow: 0 6px 18px rgba(16, 185, 129, 0.35);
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
        <div class="brand-logo">P</div>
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

