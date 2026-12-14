import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/game_constants.dart';
import '../core/constants/supabase_config.dart';
import '../models/habit.dart';
import '../models/leaderboard_entry.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import 'storage_service.dart';
import 'streak_experiment_service.dart';

enum SyncStatus { onlineLive, offlineCached, syncing }

/// Exponential backoff with jitter for retry logic.
class _RetryBackoff {
  static const _baseDelay = Duration(milliseconds: 500);
  static const _maxDelay = Duration(seconds: 15);
  static final _rng = Random();

  static Duration delay(int attempt) {
    final exp = _baseDelay.inMilliseconds * (1 << (attempt < 5 ? attempt : 5));
    final jitter = _rng.nextInt(200);
    final ms = exp + jitter;
    return Duration(
      milliseconds: ms > _maxDelay.inMilliseconds
          ? _maxDelay.inMilliseconds
          : ms,
    );
  }
}

/// Offline-first cloud sync for Pawkets.
///
/// Design rules:
/// - The local database is always the source of truth. Sync never blocks,
///   never throws at the UI, and never overwrites newer local state.
/// - Cloud access goes through ownership-gated RPCs (see
///   supabase/migrations/20260925_security_rls.sql): every write and every
///   backup read presents the account's owner secret, and the server stores
///   only a bcrypt hash of it. Direct table access is denied to anon.
/// - There is no connectivity probe: requests are attempted optimistically
///   and their outcome sets the status. Offline means "the request failed",
///   never "we guessed from a DNS lookup".
/// - Only signed-in accounts sync. Guests stay fully local.
class SyncService {
  final StorageService _storage;
  bool _isOnline = false;
  SyncStatus _status = SyncStatus.offlineCached;
  final _statusController = StreamController<SyncStatus>.broadcast();

  late final Dio _dio;

  /// Leaderboard cache TTL: 15 minutes.
  static const _leaderboardCacheTtl = Duration(minutes: 15);
  DateTime? _lastLeaderboardFetch;

  SyncService(this._storage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: SupabaseConfig.url,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 8),
        headers: {
          'apikey': SupabaseConfig.anonKey,
          'Authorization': 'Bearer ${SupabaseConfig.anonKey}',
          'Content-Type': 'application/json',
        },
      ),
    );
  }

  bool get isOnline => _isOnline;
  SyncStatus get status => _status;
  Stream<SyncStatus> get statusStream => _statusController.stream;

  void _setStatus(SyncStatus next) {
    if (_status == next) return;
    _status = next;
    _statusController.add(next);
  }

  bool get _enabled =>
      SupabaseConfig.isConfigured &&
      !kIsWeb &&
      !Platform.environment.containsKey('FLUTTER_TEST');

  /// Owner secret of the active signed-in account (null for guests).
  Future<String?> _activeSecret() async {
    final email = _storage.loadActiveSessionUserEmail();
    if (email == null || email.isEmpty) return null;
    return _storage.loadOwnerSecret(email);
  }

  // ── RPC primitive ───────────────────────────────────────────────────────

  /// Calls a Postgres function. Returns null on permanent failure (4xx, e.g.
  /// wrong secret) or after transient retries are exhausted.
  Future<dynamic> _rpc(String fn, Map<String, dynamic> args) async {
    const maxRetries = 2;
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final response = await _dio.post('/rest/v1/rpc/$fn', data: args);
        _isOnline = true;
        _setStatus(SyncStatus.onlineLive);
        return response.data;
      } on DioException catch (e) {
        final code = e.response?.statusCode;
        if (code != null && code >= 400 && code < 500 && code != 429) {
          _setStatus(
            code == 401 || code == 403
                ? SyncStatus.offlineCached
                : SyncStatus.onlineLive,
          );
          debugPrint('Sync RPC $fn rejected ($code)');
          return null;
        }
        if (attempt == maxRetries || e.type == DioExceptionType.cancel) {
          _isOnline = false;
          _setStatus(SyncStatus.offlineCached);
          return null;
        }
        await Future.delayed(_RetryBackoff.delay(attempt));
      }
    }
    return null;
  }

  // ── Leaderboard ─────────────────────────────────────────────────────────

  Map<String, dynamic> _leaderboardArgs(
    String id,
    String secret,
    UserProfile profile,
    Pet pet,
  ) {
    return {
      'p_id': id,
      'p_secret': secret,
      'p_username': profile.username,
      'p_country': profile.countryCode,
      'p_pet_name': pet.name,
      'p_pet_species': pet.species.name,
      'p_pet_level': pet.level,
      'p_weekly_xp': profile.weekXpAsOf(DateTime.now()),
      'p_rank_tier': profile.rankTier.name,
    };
  }

  /// Push the signed-in user's leaderboard row (ownership-gated).
  Future<void> syncUpstream({
    required UserProfile profile,
    required Pet pet,
  }) async {
    if (!_enabled) return;
    final secret = await _activeSecret();
    if (secret == null) return; // Guest or account without a stored secret.

    await _flushQueue(secret);

    final ok = await _rpc(
      'leaderboard_write',
      _leaderboardArgs(profile.id, secret, profile, pet),
    );
    if (ok == null) {
      // Transient failure: keep a single-slot pending snapshot (secret is
      // filled in at flush time from secure storage).
      await _storage.enqueueSyncMutation(
        _leaderboardArgs(profile.id, '', profile, pet),
      );
    }
  }

  /// Sends queued snapshots with the current secret. Returns true when the
  /// queue drained.
  Future<bool> _flushQueue(String secret) async {
    final queue = _storage.loadSyncQueue();
    if (queue.isEmpty || !_enabled) return false;

    for (final item in queue) {
      final args = Map<String, dynamic>.from(item);
      final queuedSecret = args['p_secret'] as String?;
      if (queuedSecret == null || queuedSecret.isEmpty) {
        args['p_secret'] = secret;
      }
      final ok = await _rpc('leaderboard_write', args);
      if (ok != true) return false;
    }
    await _storage.clearSyncQueue();
    return true;
  }

  /// Fetch the global leaderboard (public read) with a 15-minute cache.
  Future<List<LeaderboardEntry>> fetchLiveLeaderboard({
    required UserProfile currentUserProfile,
    required Pet currentPet,
  }) async {
    if (_lastLeaderboardFetch != null &&
        DateTime.now().difference(_lastLeaderboardFetch!) <
            _leaderboardCacheTtl) {
      return _loadCachedOrLocalLeaderboard(currentUserProfile, currentPet);
    }

    if (_enabled) {
      try {
        final response = await _dio.get(
          '/rest/v1/leaderboard_entries',
          queryParameters: {
            'select': '*',
            'order': 'weekly_xp.desc',
            'limit': 50,
          },
        );

        if (response.statusCode == 200) {
          final list = response.data as List<dynamic>;
          _lastLeaderboardFetch = DateTime.now();
          _isOnline = true;
          _setStatus(SyncStatus.onlineLive);

          final results = list.map((item) {
            final map = item as Map<String, dynamic>;
            final isCurrent = map['id'] == currentUserProfile.id;
            return LeaderboardEntry(
              id: map['id'] as String,
              username: isCurrent
                  ? currentUserProfile.effectiveDisplayName
                  : (map['username'] as String),
              country: isCurrent
                  ? currentUserProfile.countryCode
                  : (map['country'] as String? ?? 'NP'),
              petName: isCurrent
                  ? currentPet.name
                  : (map['pet_name'] as String? ?? 'Pet'),
              petSpecies: isCurrent
                  ? currentPet.species
                  : PetSpecies.values.firstWhere(
                      (s) => s.name == map['pet_species'],
                      orElse: () => PetSpecies.redPanda,
                    ),
              petLevel: isCurrent
                  ? currentPet.level
                  : ((map['pet_level'] as num?)?.toInt() ?? 1),
              weeklyXp: isCurrent
                  ? (currentUserProfile.weekXpAsOf(DateTime.now()) > 0
                      ? currentUserProfile.weekXpAsOf(DateTime.now())
                      : ((map['weekly_xp'] as num?)?.toInt() ?? 0))
                  : ((map['weekly_xp'] as num?)?.toInt() ?? 0),
              rankTier: isCurrent
                  ? currentUserProfile.rankTier
                  : RankTier.values.firstWhere(
                      (r) => r.name == map['rank_tier'],
                      orElse: () => RankTier.bronze,
                    ),
              streakDays: isCurrent
                  ? StreakExperimentService.computeSanctuaryStreak(
                      _storage.loadHabits(),
                      DateTime.now(),
                    )
                  // Honest zero when the server row has no streak yet;
                  // never fabricate another user's streak.
                  : ((map['streak_days'] as num?)?.toInt() ?? 0),
              isCurrentUser: isCurrent,
            );
          }).toList();

          if (results.isNotEmpty) {
            await _cacheLeaderboard(results);
            return results;
          }
        }
      } catch (e) {
        _isOnline = false;
        _setStatus(SyncStatus.offlineCached);
        debugPrint('Leaderboard unavailable, using cache: $e');
      }
    }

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
    LeaderboardEntry localEntry() => LeaderboardEntry(
      id: userProfile.id,
      username: userProfile.effectiveDisplayName,
      country: userProfile.countryCode,
      petName: pet.name,
      petSpecies: pet.species,
      petLevel: pet.level,
      weeklyXp: userProfile.weekXpAsOf(DateTime.now()),
      rankTier: userProfile.rankTier,
      streakDays: StreakExperimentService.computeSanctuaryStreak(
        _storage.loadHabits(),
        DateTime.now(),
      ),
      isCurrentUser: true,
    );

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
          final self = localEntry();
          bool isSameUser(LeaderboardEntry e) =>
              e.id == userProfile.id ||
              e.isCurrentUser ||
              (userProfile.username.isNotEmpty &&
                  e.username.toLowerCase() == userProfile.username.toLowerCase());

          final updated = <LeaderboardEntry>[];
          bool selfAdded = false;

          for (final e in cached) {
            if (isSameUser(e)) {
              if (!selfAdded) {
                final effectiveXp = self.weeklyXp > 0
                    ? self.weeklyXp
                    : (e.weeklyXp > 0 ? e.weeklyXp : self.weeklyXp);
                updated.add(self.copyWith(weeklyXp: effectiveXp));
                selfAdded = true;
              }
            } else {
              updated.add(e.copyWith(isCurrentUser: false));
            }
          }
          if (!selfAdded) {
            updated.add(self);
          }
          updated.sort((a, b) => b.weeklyXp.compareTo(a.weeklyXp));
          return updated;
        }
      } catch (_) {}
    }

    return [localEntry()];
  }

  // ── Full backup / restore ───────────────────────────────────────────────

  /// Full document backup of a signed-in account. Silent no-op offline or
  /// when no ownership secret is stored yet.
  Future<bool> backupUserData({
    required UserProfile profile,
    required Pet pet,
    required List<Habit> habits,
    Map<String, dynamic>? authData,
  }) async {
    if (!_enabled) return false;
    final secret = await _activeSecret();
    if (secret == null) return false;

    try {
      final email = _storage.loadActiveSessionUserEmail();
      final effectiveId = (email != null && email.isNotEmpty)
          ? 'profile_${email.toLowerCase().trim()}'
          : profile.id;

      final profileMap = profile.toJson();
      if (authData != null) {
        final sanitizedAuth = Map<String, dynamic>.from(authData)
          ..remove('passwordHash')
          ..remove('salt');
        profileMap['auth_record'] = sanitizedAuth;
      } else if (email != null && email.isNotEmpty) {
        final db = _storage.loadUsersDatabase();
        final userJson = db[email.toLowerCase().trim()];
        if (userJson != null) {
          final sanitizedAuth = Map<String, dynamic>.from(userJson)
            ..remove('passwordHash')
            ..remove('salt');
          profileMap['auth_record'] = sanitizedAuth;
        }
      }

      final ok = await _rpc('backup_write', {
        'p_id': effectiveId,
        'p_secret': secret,
        'p_profile': profileMap,
        'p_pet': pet.toJson(),
        'p_habits': habits.map((h) => h.toJson()).toList(),
      });
      return ok == true;
    } catch (e) {
      debugPrint('Cloud backup notice: $e');
      return false;
    }
  }

  /// Reads the account's cloud backup using an explicit secret (used during
  /// sign-in recovery, before a session exists). Returns null when the row is
  /// missing or the secret does not prove ownership.
  Future<Map<String, dynamic>?> restoreUserData(
    String userId,
    String secret,
  ) async {
    if (!_enabled) return null;

    try {
      final result = await _rpc('backup_read', {
        'p_id': userId,
        'p_secret': secret,
      });
      if (result is List && result.isNotEmpty && result.first is Map) {
        return Map<String, dynamic>.from(result.first as Map);
      }
      return null;
    } catch (e) {
      debugPrint('Cloud restore notice: $e');
      return null;
    }
  }

  /// Removes all of the account's cloud rows (backup, leaderboard, owner).
  Future<void> deleteCloudData(String userId, String secret) async {
    if (!_enabled) return;
    try {
      await _rpc('backup_delete', {'p_id': userId, 'p_secret': secret});
    } catch (e) {
      debugPrint('Cloud delete notice: $e');
    }
  }

  /// Rotates the stored ownership hash after a password change. Best-effort:
  /// returns when no owner row exists yet (it will be claimed on first write).
  Future<void> rotateOwnerSecret(
    String userId,
    String previousSecret,
    String newSecret,
  ) async {
    if (!_enabled) return;
    try {
      await _rpc('owner_rotate', {
        'p_id': userId,
        'p_old_secret': previousSecret,
        'p_new_secret': newSecret,
      });
    } catch (e) {
      debugPrint('Owner rotate notice: $e');
    }
  }

  /// Invalidates the in-memory leaderboard cache (used by pull-to-refresh).
  void invalidateLeaderboardCache() {
    _lastLeaderboardFetch = null;
  }

  void dispose() {
    _statusController.close();
    _dio.close();
  }
}
