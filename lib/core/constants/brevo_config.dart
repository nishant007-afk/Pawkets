/// Brevo (Sendinblue) transactional email configuration.
class BrevoConfig {
  BrevoConfig._();

  /// Brevo API Key (or SMTP Key).
  static const String apiKey = 'xsmtpsib-c0b585fcce2dc4068128313212c4bee82dfb25cd0a6f34d9509f0f0cc44f912e-jySeEzR7LolcgwhF';

  /// Brevo v3 Transactional Email REST endpoint.
  static const String apiUrl = 'https://api.brevo.com/v3/smtp/email';

  /// Sender email address verified on your Brevo account.
  /// Note: If you registered Brevo with a personal email, set this to that email.
  static const String senderEmail = 'auth@pawkets.app';

  /// Display name for the sender.
  static const String senderName = 'Pawkets Companion';

  /// Whether real email dispatching is active.
  static bool get isConfigured => apiKey.isNotEmpty && !apiKey.startsWith('YOUR_');
}
