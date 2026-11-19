/// Transactional email configuration.
///
/// The mobile client must never contain a Brevo API key. Configure a small
/// authenticated edge function that owns the provider credential instead:
/// `flutter build apk --dart-define=TRANSACTIONAL_EMAIL_URL=https://...`
class BrevoConfig {
  BrevoConfig._();

  static const String transactionalEmailUrl = String.fromEnvironment(
    'TRANSACTIONAL_EMAIL_URL',
    defaultValue:
        'https://script.google.com/macros/s/AKfycbyUh5QDu2sy-gtq99vh8_IDZwRJfWB9nxHmbAH2uXtc51ZJuA2f8ktLzrUcuezqVLSM/exec',
  );

  static bool get isConfigured => transactionalEmailUrl.startsWith('https://');

  // Compatibility symbols for older generated code. No provider credential
  // is ever shipped in the client.
  static const String apiKey = '';
  static const String apiUrl = '';
  static const String senderEmail = 'pawkets.noreply@gmail.com';
  static const String senderName = 'Pawkets';
}
