/// Brevo (Sendinblue) transactional email configuration.
class BrevoConfig {
  BrevoConfig._();

  /// Brevo REST API key (xkeysib-...).
  static const String apiKey = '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';

  /// Brevo v3 Transactional Email REST endpoint.
  static const String apiUrl = 'https://api.brevo.com/v3/smtp/email';

  /// Sender email address verified on your Brevo account.
  static const String senderEmail = 'goalspace.noreply@gmail.com';

  /// Display name for the sender.
  static const String senderName = 'Pawkets';

  /// Whether real email dispatching is active.
  static bool get isConfigured => apiKey.isNotEmpty && !apiKey.startsWith('YOUR_');
}
