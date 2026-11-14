import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/supabase_config.dart';

class TelemetryService {
  TelemetryService._();

  static final TelemetryService instance = TelemetryService._();

  Future<void> logError({
    required String message,
    String? stackTrace,
    String? context,
  }) async {
    // Never send telemetry during automated tests or on web
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }

    if (!SupabaseConfig.isConfigured) {
      return;
    }

    try {
      final client = HttpClient();
      try {
        final uri = Uri.parse(
          '${SupabaseConfig.url}/rest/v1/client_error_logs',
        );
        final request = await client.postUrl(uri);
        request.headers.set('apikey', SupabaseConfig.anonKey);
        request.headers.set(
          'Authorization',
          'Bearer ${SupabaseConfig.anonKey}',
        );
        request.headers.set('Content-Type', 'application/json');

        final payload = jsonEncode({
          'message': message,
          'stack_trace': stackTrace ?? '',
          'context': context ?? 'general',
          'platform': Platform.operatingSystem,
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });

        request.write(payload);
        final response = await request.close().timeout(
          const Duration(seconds: 4),
        );
        await response.drain();

        if (response.statusCode >= 300) {
          debugPrint(
            'Telemetry notice: failed to report with status ${response.statusCode}',
          );
        }
      } catch (_) {
        // Telemetry must never crash the app or interrupt user experience
      } finally {
        client.close();
      }
    } catch (_) {
      // Outer catch for any unexpected errors
    }
  }
}
