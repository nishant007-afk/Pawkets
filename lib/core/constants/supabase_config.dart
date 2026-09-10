class SupabaseConfig {
  SupabaseConfig._();

  /// Paste your free Supabase Project URL here from https://supabase.com/dashboard/project/_/settings/api
  /// Example: 'https://xyzcompany.supabase.co'
  /// Paste your free Supabase Project URL here
  static const String _rawUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wdrjpxcfjlkigkzqjuzu.supabase.co',
  );

  /// Normalized base URL without trailing slashes or /rest/v1 suffix
  static String get url {
    var trimmed = _rawUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.endsWith('/rest/v1')) {
      trimmed = trimmed.substring(0, trimmed.length - '/rest/v1'.length);
    }
    return trimmed;
  }

  /// Paste your free Supabase Project anon/public API key here
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_vYe0Q8Fnuli1vc8DSGy1IA_0or4akig',
  );

  /// Returns true if valid Supabase cloud credentials have been supplied
  static bool get isConfigured =>
      url.isNotEmpty &&
      url.startsWith('https://') &&
      anonKey.isNotEmpty &&
      anonKey.length > 20;
}
