import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/supabase_config.dart';

class RemoteConfig {
  final double xpMultiplier;
  final String? announcement;
  final bool maintenanceMode;
  final int minVersionCode;

  const RemoteConfig({
    this.xpMultiplier = 1.0,
    this.announcement,
    this.maintenanceMode = false,
    this.minVersionCode = 1,
  });

  factory RemoteConfig.fromMap(Map<String, dynamic> map) {
    return RemoteConfig(
      xpMultiplier: (map['xp_multiplier'] as num?)?.toDouble() ?? 1.0,
      announcement: map['announcement'] as String?,
      maintenanceMode: map['maintenance_mode'] as bool? ?? false,
      minVersionCode: (map['min_version_code'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'xp_multiplier': xpMultiplier,
      'announcement': announcement,
      'maintenance_mode': maintenanceMode,
      'min_version_code': minVersionCode,
    };
  }
}

class RemoteConfigService {
  final SharedPreferences _prefs;
  RemoteConfig _currentConfig = const RemoteConfig();

  static const String _cacheKey = 'hp_remote_config_v1';

  RemoteConfigService(this._prefs) {
    _loadFromCache();
  }

  RemoteConfig get current => _currentConfig;

  void _loadFromCache() {
    final raw = _prefs.getString(_cacheKey);
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _currentConfig = RemoteConfig.fromMap(map);
      } catch (_) {
        _currentConfig = const RemoteConfig();
      }
    }
  }

  Future<RemoteConfig> fetchRemoteConfig() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return _currentConfig;
    }

    if (!SupabaseConfig.isConfigured) {
      return _currentConfig;
    }

    try {
      final client = HttpClient();
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/app_config?select=key,value',
      );
      final request = await client.getUrl(uri);
      request.headers.set('apikey', SupabaseConfig.anonKey);
      request.headers.set('Authorization', 'Bearer ${SupabaseConfig.anonKey}');

      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final list = jsonDecode(body) as List<dynamic>;
        client.close();

        final configMap = <String, dynamic>{};
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final key = item['key'] as String?;
            final val = item['value'];
            if (key != null) {
              configMap[key] = val;
            }
          }
        }

        _currentConfig = RemoteConfig.fromMap(configMap);
        await _prefs.setString(_cacheKey, jsonEncode(_currentConfig.toMap()));
      } else {
        client.close();
      }
    } catch (e) {
      debugPrint('RemoteConfig fetch notice: $e');
    }

    return _currentConfig;
  }
}
