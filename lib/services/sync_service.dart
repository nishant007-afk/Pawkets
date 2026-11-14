import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/constants/game_constants.dart';
import '../core/constants/supabase_config.dart';
import '../models/habit.dart';
import '../models/leaderboard_entry.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import 'storage_service.dart';

enum SyncStatus { onlineLive, offlineCached, syncing }

class SyncService {
  final StorageService _storage;
  bool _isOnline = false;
  SyncStatus _status = SyncStatus.offlineCached;
  final _statusController = StreamController<SyncStatus>.broadcast();

  Timer? _periodicCheckTimer;

  SyncService(this._storage) {
    _checkConnectivity();
    // In production, check connectivity periodically every 30 seconds
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _periodicCheckTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _checkConnectivity(),
      );
    }
  }

  bool get isOnline => _isOnline;
  SyncStatus get status => _status;
  Stream<SyncStatus> get statusStream => _statusController.stream;

  Future<bool> _checkConnectivity() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _isOnline = false;
      _status = SyncStatus.offlineCached;
      return false;
    }

    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      final connected = result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      _isOnline = connected;
      _status = connected ? SyncStatus.onlineLive : SyncStatus.offlineCached;
      _statusController.add(_status);
      return connected;
    } catch (_) {
      _isOnline = false;
      _status = SyncStatus.offlineCached;
      _statusController.add(_status);
      return false;
    }
  }

  /// Sync local user profile, pet stats, and XP up to the cloud
  Future<void> syncUpstream({
    required UserProfile profile,
    required Pet pet,
  }) async {
    final connected = await _checkConnectivity();
    if (!connected || !SupabaseConfig.isConfigured) {
      // Offline: changes safely stay in local database
      return;
    }

    try {
      _status = SyncStatus.syncing;
      _statusController.add(_status);

      // Perform cloud sync payload (HTTP REST to Supabase PostgREST endpoint)
      final client = HttpClient();
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/leaderboard_entries',
      );
      final request = await client.postUrl(uri);
      request.headers.set('apikey', SupabaseConfig.anonKey);
      request.headers.set('Authorization', 'Bearer ${SupabaseConfig.anonKey}');
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('Prefer', 'resolution=merge-duplicates');

      final payload = jsonEncode({
        'id': profile.id,
        'username': profile.username,
        'country': profile.countryCode,
        'pet_name': pet.name,
        'pet_species': pet.species.name,
        'pet_level': pet.level,
        'weekly_xp': pet.totalXpFed,
        'rank_tier': profile.rankTier.name,
        'updated_at': DateTime.now().toIso8601String(),
      });

      request.write(payload);
      final response = await request.close().timeout(
        const Duration(seconds: 5),
      );
      client.close();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _status = SyncStatus.onlineLive;
      } else {
        _status = SyncStatus.offlineCached;
      }
      _statusController.add(_status);
    } catch (e) {
      debugPrint('Supabase sync warning (will retry when reconnected): $e');
      _status = SyncStatus.offlineCached;
      _statusController.add(_status);
    }
  }

  /// Fetch live global leaderboard from cloud, falling back to cached/local standings
  Future<List<LeaderboardEntry>> fetchLiveLeaderboard({
    required UserProfile currentUserProfile,
    required Pet currentPet,
  }) async {
    final connected = await _checkConnectivity();

    if (connected && SupabaseConfig.isConfigured) {
      try {
        final client = HttpClient();
        final uri = Uri.parse(
          '${SupabaseConfig.url}/rest/v1/leaderboard_entries?select=*&order=weekly_xp.desc&limit=50',
        );
        final request = await client.getUrl(uri);
        request.headers.set('apikey', SupabaseConfig.anonKey);
        request.headers.set(
          'Authorization',
          'Bearer ${SupabaseConfig.anonKey}',
        );

        final response = await request.close().timeout(
          const Duration(seconds: 4),
        );
        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final list = jsonDecode(body) as List<dynamic>;
          client.close();

          final results = list.map((item) {
            final map = item as Map<String, dynamic>;
            final isCurrent = map['id'] == currentUserProfile.id;
            return LeaderboardEntry(
              id: map['id'] as String,
              username: map['username'] as String,
              country: map['country'] as String? ?? 'NP',
              petName: map['pet_name'] as String? ?? 'Companion',
              petSpecies: PetSpecies.values.firstWhere(
                (s) => s.name == map['pet_species'],
                orElse: () => PetSpecies.redPanda,
              ),
              petLevel: (map['pet_level'] as num?)?.toInt() ?? 1,
              weeklyXp: (map['weekly_xp'] as num?)?.toInt() ?? 0,
              rankTier: RankTier.values.firstWhere(
                (r) => r.name == map['rank_tier'],
                orElse: () => RankTier.bronze,
              ),
              isCurrentUser: isCurrent,
            );
          }).toList();

          if (results.isNotEmpty) {
            // Save to offline cache
            await _cacheLeaderboard(results);
            return results;
          }
        }
        client.close();
      } catch (e) {
        debugPrint('Failed to query live Supabase leaderboard: $e');
      }
    }

    // Fallback: return cached entries or local standings
    return _loadCachedOrLocalLeaderboard(currentUserProfile, currentPet);
  }

  Future<void> _cacheLeaderboard(List<LeaderboardEntry> list) async {
    try {
      final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
      await _storage.saveCachedLeaderboard(encoded);
    } catch (_) {}
  }

  List<LeaderboardEntry> _loadCachedOrLocalLeaderboard(
    UserProfile userProfile,
    Pet pet,
  ) {
    // Check if there are cached live standings from a previous successful online sync
    final raw = _storage.loadCachedLeaderboard();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        final cached = decoded
            .map(
              (item) => LeaderboardEntry.fromJson(item as Map<String, dynamic>),
            )
            .toList();
        if (cached.isNotEmpty) {
          // Merge or update current user's entry
          final idx = cached.indexWhere((e) => e.id == userProfile.id);
          final updatedUserEntry = LeaderboardEntry(
            id: userProfile.id,
            username: userProfile.username,
            country: userProfile.countryCode,
            petName: pet.name,
            petSpecies: pet.species,
            petLevel: pet.level,
            weeklyXp: pet.totalXpFed,
            rankTier: userProfile.rankTier,
            isCurrentUser: true,
          );
          if (idx >= 0) {
            cached[idx] = updatedUserEntry;
          } else {
            cached.add(updatedUserEntry);
          }
          cached.sort((a, b) => b.weeklyXp.compareTo(a.weeklyXp));
          return cached;
        }
      } catch (_) {}
    }

    // No fake/dummy competitors: return the user's authentic entry alone
    final currentUserEntry = LeaderboardEntry(
      id: userProfile.id,
      username: userProfile.username,
      country: userProfile.countryCode,
      petName: pet.name,
      petSpecies: pet.species,
      petLevel: pet.level,
      weeklyXp: pet.totalXpFed,
      rankTier: userProfile.rankTier,
      isCurrentUser: true,
    );

    return [currentUserEntry];
  }

  /// Full cloud backup: preserves user profile, pet stats, and all habits in cloud
  Future<bool> backupUserData({
    required UserProfile profile,
    required Pet pet,
    required List<Habit> habits,
  }) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }

    final connected = await _checkConnectivity();
    if (!connected || !SupabaseConfig.isConfigured) {
      return false;
    }

    try {
      final client = HttpClient();
      final uri = Uri.parse('${SupabaseConfig.url}/rest/v1/user_backups');
      final request = await client.postUrl(uri);
      request.headers.set('apikey', SupabaseConfig.anonKey);
      request.headers.set('Authorization', 'Bearer ${SupabaseConfig.anonKey}');
      request.headers.set('Content-Type', 'application/json');
      request.headers.set('Prefer', 'resolution=merge-duplicates');

      final payload = jsonEncode({
        'user_id': profile.id,
        'profile_data': profile.toJson(),
        'pet_data': pet.toJson(),
        'habits_data': habits.map((h) => h.toJson()).toList(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      request.write(payload);
      final response = await request.close().timeout(
        const Duration(seconds: 6),
      );
      final success = response.statusCode >= 200 && response.statusCode < 300;
      client.close();
      return success;
    } catch (e) {
      debugPrint('Cloud backup notice: $e');
      return false;
    }
  }

  /// Restore user account and habits from cloud backup
  Future<Map<String, dynamic>?> restoreUserData(String userId) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return null;
    }

    final connected = await _checkConnectivity();
    if (!connected || !SupabaseConfig.isConfigured) {
      return null;
    }

    try {
      final client = HttpClient();
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/user_backups?user_id=eq.$userId&select=*',
      );
      final request = await client.getUrl(uri);
      request.headers.set('apikey', SupabaseConfig.anonKey);
      request.headers.set('Authorization', 'Bearer ${SupabaseConfig.anonKey}');

      final response = await request.close().timeout(
        const Duration(seconds: 6),
      );
      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final list = jsonDecode(body) as List<dynamic>;
        client.close();
        if (list.isNotEmpty && list.first is Map<String, dynamic>) {
          return list.first as Map<String, dynamic>;
        }
      } else {
        client.close();
      }
    } catch (e) {
      debugPrint('Cloud restore notice: $e');
    }
    return null;
  }

  void dispose() {
    _periodicCheckTimer?.cancel();
    _statusController.close();
  }
}
