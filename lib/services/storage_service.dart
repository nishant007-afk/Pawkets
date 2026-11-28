import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import '../core/constants/game_constants.dart';
import 'secure_storage_service.dart';
import 'cloud_messaging_service.dart';

class StorageService {
  static const String _habitsKey = 'hp_habits_v2';
  static const String _petKey = 'hp_pet_v2';
  static const String _profileKey = 'hp_profile_v2';
  static const String _darkModeKey = 'hp_dark_mode_v2';
  static const String _customCategoriesKey = 'hp_custom_categories_v1';
  static const String _seenTutorialKey = 'hp_seen_tutorial_v1';
  static const String _seenHomeWalkthroughKey = 'hp_seen_home_walkthrough_v1';
  static const String _hasCompletedAuthGateKey = 'hp_completed_auth_gate_v1';
  static const String _activeEmailCacheKey = 'hp_active_email_cache_v1';

  final SharedPreferences _prefs;
  final SecureStorageService _secure;

  SharedPreferences get prefs => _prefs;
  SecureStorageService get secure => _secure;

  final Map<String, Map<String, dynamic>> _inMemoryUsersDb = {};
  Map<String, dynamic>? _inMemoryPendingOtp;

  StorageService(this._prefs, [SecureStorageService? secure])
    : _secure = secure ?? SecureStorageService() {
    // Synchronously hydrate users DB and pending OTP from device SharedPreferences cache
    final cachedDb = _prefs.getString(_usersDbCacheKey);
    if (cachedDb != null && cachedDb.isNotEmpty) {
      try {
        final decoded = jsonDecode(cachedDb) as Map<String, dynamic>;
        decoded.forEach((key, val) {
          if (val is Map<String, dynamic>) {
            _inMemoryUsersDb[key.toLowerCase()] = val;
          }
        });
      } catch (_) {}
    }

    final cachedOtp = _prefs.getString(_pendingOtpKey);
    if (cachedOtp != null && cachedOtp.isNotEmpty) {
      try {
        _inMemoryPendingOtp = jsonDecode(cachedOtp) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  static Future<StorageService> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final secure = SecureStorageService();
    final service = StorageService(prefs, secure);
    await service.syncUsersDatabaseFromSecure();
    return service;
  }

  // ── Session (sync cache + encrypted) ────────────────────────────────────

  /// Cloud ownership secret passthroughs (see SecureStorageService).
  Future<String?> loadOwnerSecret(String email) =>
      _secure.loadOwnerSecret(email);
  Future<void> saveOwnerSecret(String email, String secret) =>
      _secure.saveOwnerSecret(email, secret);

  static const String _usersDbCacheKey = 'hp_users_db_cache_v1';
  static const String _sessionLastActiveKey = 'hp_session_last_active_v1';
  static const String _pendingOtpKey = 'hp_pending_otp_v1';

  /// Synchronous access to active email for key generation.
  String? loadActiveSessionUserEmail() {
    return _prefs.getString(_activeEmailCacheKey);
  }

  /// Persist session to both encrypted storage and sync cache.
  Future<void> saveActiveSessionUserEmail(String? email) async {
    if (email == null || email.isEmpty) {
      await _prefs.remove(_activeEmailCacheKey);
      await _secure.saveActiveSessionUserEmail(null);
    } else {
      final clean = email.toLowerCase().trim();
      await _prefs.setString(_activeEmailCacheKey, clean);
      await _secure.saveActiveSessionUserEmail(clean);
    }
  }

  // ── Users Database (in-memory + encrypted keystore + persistent cache) ────

  /// Synchronous load from secure memory cache.
  /// Hydrated from persistent cache at boot and [SecureStorageService].
  Map<String, Map<String, dynamic>> loadUsersDatabase() {
    return Map<String, Map<String, dynamic>>.from(_inMemoryUsersDb);
  }

  /// Save to memory cache, persistent SharedPreferences backup, and encrypted storage.
  Future<void> saveUsersDatabase(Map<String, Map<String, dynamic>> db) async {
    _inMemoryUsersDb
      ..clear()
      ..addAll(db);
    try {
      await _prefs.setString(_usersDbCacheKey, jsonEncode(db));
    } catch (_) {}
    await _secure.saveUsersDatabase(db);
  }

  /// Hydrate in-memory credentials cache from encrypted storage or persistent cache.
  Future<void> syncUsersDatabaseFromSecure() async {
    try {
      final secureDb = await _secure.loadUsersDatabase();
      if (secureDb.isNotEmpty) {
        _inMemoryUsersDb.addAll(secureDb);
        await _prefs.setString(_usersDbCacheKey, jsonEncode(_inMemoryUsersDb));
      } else if (_inMemoryUsersDb.isNotEmpty) {
        await _secure.saveUsersDatabase(_inMemoryUsersDb);
      }
    } catch (e) {
      debugPrint('syncUsersDatabaseFromSecure error: $e');
    }

    try {
      final secureOtp = await _secure.loadPendingOtp();
      if (secureOtp != null) {
        _inMemoryPendingOtp = secureOtp;
        await _prefs.setString(_pendingOtpKey, jsonEncode(secureOtp));
      }
    } catch (_) {}
  }

  // ── Session Last Active (encrypted + sync cache) ────────────────────────

  /// Synchronous load from cache. Non-sensitive timestamp.
  DateTime? loadSessionLastActive() {
    final raw = _prefs.getString(_sessionLastActiveKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  /// Save to both cache and encrypted storage.
  Future<void> saveSessionLastActive(DateTime? time) async {
    if (time == null) {
      await _prefs.remove(_sessionLastActiveKey);
      await _secure.saveSessionLastActive(null);
    } else {
      await _prefs.setString(_sessionLastActiveKey, time.toIso8601String());
      await _secure.saveSessionLastActive(time);
    }
  }

  // ── Pending OTP (in-memory + encrypted keystore) ─────────────────────────

  /// Synchronous load from in-memory cache.
  Map<String, dynamic>? loadPendingOtp() {
    return _inMemoryPendingOtp != null
        ? Map<String, dynamic>.from(_inMemoryPendingOtp!)
        : null;
  }

  /// Save to memory cache and encrypted storage.
  /// Does NOT write active OTP codes to plaintext SharedPreferences.
  Future<void> savePendingOtp(Map<String, dynamic>? data) async {
    _inMemoryPendingOtp = data != null ? Map<String, dynamic>.from(data) : null;
    await _secure.savePendingOtp(data);
  }

  // ── OTP Request Rate Limiting ───────────────────────────────────────────

  Future<List<DateTime>> loadOtpRequestTimestamps(String email) =>
      _secure.loadOtpRequestTimestamps(email);

  Future<void> recordOtpRequestTimestamp(String email) =>
      _secure.recordOtpRequestTimestamp(email);

  // ── Login rate limiting ─────────────────────────────────────────────────

  Future<int> loadLoginAttempts() => _secure.loadLoginAttempts();

  Future<void> incrementLoginAttempts() => _secure.incrementLoginAttempts();

  Future<void> resetLoginAttempts() => _secure.resetLoginAttempts();

  Future<Duration?> remainingLockout() => _secure.remainingLockout();

  Future<Duration?> applyProgressiveLockout() =>
      _secure.applyProgressiveLockout();

  // ── Non-sensitive data (SharedPreferences) ──────────────────────────────

  bool loadHasCompletedAuthGate() {
    return _prefs.getBool(_hasCompletedAuthGateKey) ?? false;
  }

  Future<void> saveHasCompletedAuthGate(bool completed) async {
    await _prefs.setBool(_hasCompletedAuthGateKey, completed);
  }

  String get _currentHabitsKey {
    final email = loadActiveSessionUserEmail();
    if (email != null && email.isNotEmpty) {
      return 'hp_habits_usr_${email.toLowerCase().trim()}';
    }
    return 'hp_habits_guest_v5';
  }

  String get _hasSelectedStarterPetKey {
    final email = loadActiveSessionUserEmail();
    if (email != null && email.isNotEmpty) {
      return 'hp_selected_starter_pet_${email.toLowerCase().trim()}';
    }
    return 'hp_selected_starter_pet_guest_v5';
  }

  bool loadHasSelectedStarterPet() {
    return _prefs.getBool(_hasSelectedStarterPetKey) ?? false;
  }

  Future<void> saveHasSelectedStarterPet(bool selected) async {
    await _prefs.setBool(_hasSelectedStarterPetKey, selected);
  }

  String get _currentPetKey {
    final email = loadActiveSessionUserEmail();
    if (email != null && email.isNotEmpty) {
      return 'hp_pet_usr_${email.toLowerCase().trim()}';
    }
    return 'hp_pet_guest_v5';
  }

  String get _currentProfileKey {
    final email = loadActiveSessionUserEmail();
    if (email != null && email.isNotEmpty) {
      return 'hp_profile_usr_${email.toLowerCase().trim()}';
    }
    return 'hp_profile_guest_v5';
  }

  // ── Daily rollover marker ────────────────────────────────────────────────

  String get _rolloverScope =>
      loadActiveSessionUserEmail()?.toLowerCase().trim() ?? 'guest';

  /// The last calendar day the habit rollover pass ran for this scope.
  String? loadLastRolloverDate() {
    return _prefs.getString('hp_last_rollover_$_rolloverScope');
  }

  Future<void> saveLastRolloverDate(String dateKey) async {
    await _prefs.setString('hp_last_rollover_$_rolloverScope', dateKey);
  }

  // ── Guest → account data migration ──────────────────────────────────────

  /// True when the guest session has progress worth carrying into an account.
  bool guestHasProgress() {
    final raw = _prefs.getString('hp_habits_guest_v5');
    if (raw != null && raw.isNotEmpty && raw != '[]') return true;
    return _prefs.containsKey('hp_pet_guest_v5');
  }

  /// Copies guest progress into [email]'s keys. Existing account data is
  /// never overwritten - an account that already has habits keeps them.
  /// Returns true when guest data was migrated.
  Future<bool> migrateGuestDataTo(String email) async {
    if (!guestHasProgress()) return false;
    final cleanEmail = email.toLowerCase().trim();

    Future<void> carry(String guestKey, String accountKey) async {
      final guestRaw = _prefs.getString(guestKey);
      if (guestRaw == null || guestRaw.isEmpty) return;
      final existing = _prefs.getString(accountKey);
      if (existing != null && existing.isNotEmpty) return;
      await _prefs.setString(accountKey, guestRaw);
    }

    await carry('hp_habits_guest_v5', 'hp_habits_usr_$cleanEmail');
    await carry('hp_pet_guest_v5', 'hp_pet_usr_$cleanEmail');
    await carry('hp_profile_guest_v5', 'hp_profile_usr_$cleanEmail');
    await _prefs.setBool('hp_selected_starter_pet_$cleanEmail', true);
    await _prefs.setBool('hp_completed_auth_gate_$cleanEmail', true);
    await _prefs.setBool('hp_seen_tutorial_$cleanEmail', true);
    return true;
  }

  Future<void> initCleanUserData(String email, String displayName) async {
    final cleanEmail = email.toLowerCase().trim();
    final habitsKey = 'hp_habits_usr_$cleanEmail';
    final petKey = 'hp_pet_usr_$cleanEmail';
    final profileKey = 'hp_profile_usr_$cleanEmail';

    await _prefs.setString(habitsKey, jsonEncode([]));

    final freshPet = Pet(
      id: 'pet_$cleanEmail',
      name: 'Rinzo',
      species: PetSpecies.redPanda,
      level: 1,
      currentXp: 0,
      availableFoodXp: 0,
      totalXpFed: 0,
      happiness: 1.0,
      stage: 1,
    );
    await _prefs.setString(petKey, jsonEncode(freshPet.toJson()));
    await _prefs.setBool('hp_selected_starter_pet_$cleanEmail', true);
    await _prefs.setBool('hp_completed_auth_gate_$cleanEmail', true);
    await _prefs.setBool('hp_seen_tutorial_$cleanEmail', true);

    final freshProfile = UserProfile(
      id: 'profile_$cleanEmail',
      username: displayName.trim(),
      countryCode: 'NP',
      totalLifetimeXp: 0,
      streakShields: 0,
    );
    await _prefs.setString(profileKey, jsonEncode(freshProfile.toJson()));
  }

  List<Habit> loadHabits() {
    final raw = _prefs.getString(_currentHabitsKey);
    if (raw == null || raw.isEmpty) {
      return <Habit>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final habits = <Habit>[];
      var skipped = 0;
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          skipped++;
          continue;
        }
        try {
          habits.add(Habit.fromJson(item));
        } catch (_) {
          // One unreadable entry must not cost the user every other habit.
          skipped++;
        }
      }
      if (skipped > 0) {
        debugPrint(
          'Skipped $skipped unreadable habit entries in $_currentHabitsKey',
        );
      }
      return habits;
    } catch (e) {
      debugPrint('Habits data unreadable for $_currentHabitsKey: $e');
      _quarantineCorrupt(_currentHabitsKey, raw);
      return <Habit>[];
    }
  }

  /// Keeps a copy of data that could not be parsed so it is not lost, and
  /// lets the app continue with a safe default instead of failing to start.
  void _quarantineCorrupt(String key, String raw) {
    try {
      _prefs.setString('${key}_unreadable_backup', raw);
    } catch (_) {}
  }

  Future<void> saveHabits(List<Habit> habits) async {
    final encoded = jsonEncode(habits.map((h) => h.toJson()).toList());
    await _prefs.setString(_currentHabitsKey, encoded);
  }

  Pet loadPet() {
    final raw = _prefs.getString(_currentPetKey);
    if (raw == null || raw.isEmpty) {
      return const Pet(
        id: 'default_pet_1',
        name: 'Rinzo',
        species: PetSpecies.redPanda,
        level: 1,
        currentXp: 0,
        availableFoodXp: 0,
        happiness: 1.0,
        stage: 1,
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return Pet.fromJson(decoded);
    } catch (e) {
      debugPrint('Pet data unreadable for $_currentPetKey: $e');
      _quarantineCorrupt(_currentPetKey, raw);
      return const Pet(
        id: 'default_pet_1',
        name: 'Rinzo',
        species: PetSpecies.redPanda,
        level: 1,
        currentXp: 0,
        availableFoodXp: 0,
        happiness: 1.0,
        stage: 1,
      );
    }
  }

  Future<void> savePet(Pet pet) async {
    final encoded = jsonEncode(pet.toJson());
    await _prefs.setString(_currentPetKey, encoded);
  }

  UserProfile getProfile() => loadProfile();

  UserProfile loadProfile() {
    final raw = _prefs.getString(_currentProfileKey);
    if (raw == null || raw.isEmpty) {
      return const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        countryCode: 'NP',
        totalLifetimeXp: 0,
        streakShields: 0,
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (e) {
      debugPrint('Profile data unreadable for ${_currentProfileKey}: $e');
      _quarantineCorrupt(_currentProfileKey, raw);
      return const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        countryCode: 'NP',
        totalLifetimeXp: 0,
        streakShields: 0,
      );
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final encoded = jsonEncode(profile.toJson());
    await _prefs.setString(_currentProfileKey, encoded);
    try {
      CloudMessagingService.registerUserTopic(
        username: profile.username,
        userId: profile.id,
      ).catchError((_) {});
    } catch (_) {}
  }

  bool loadDarkMode() {
    return _prefs.getBool(_darkModeKey) ?? false;
  }

  Future<void> saveDarkMode(bool isDark) async {
    await _prefs.setBool(_darkModeKey, isDark);
  }

  bool loadDailyReminders() {
    return _prefs.getBool('hp_daily_reminders_v1') ?? true;
  }

  Future<void> saveDailyReminders(bool enabled) async {
    await _prefs.setBool('hp_daily_reminders_v1', enabled);
  }

  String loadDailyReminderTime() {
    return _prefs.getString('hp_daily_reminder_time_v1') ?? '20:00';
  }

  Future<void> saveDailyReminderTime(String timeStr) async {
    await _prefs.setString('hp_daily_reminder_time_v1', timeStr);
  }

  bool loadSoundFx() {
    return _prefs.getBool('hp_sound_fx_v1') ?? true;
  }

  Future<void> saveSoundFx(bool enabled) async {
    await _prefs.setBool('hp_sound_fx_v1', enabled);
  }

  bool loadHapticFeedback() {
    return _prefs.getBool('hp_haptic_feedback_v1') ?? true;
  }

  Future<void> saveHapticFeedback(bool enabled) async {
    await _prefs.setBool('hp_haptic_feedback_v1', enabled);
  }

  List<int> loadClaimedMilestones() {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    final raw = _prefs.getStringList('hp_claimed_milestones_$email');
    if (raw == null) return [];
    return raw.map((s) => int.tryParse(s) ?? 0).where((i) => i > 0).toList();
  }

  Future<void> saveClaimedMilestone(int milestone) async {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    final current = loadClaimedMilestones();
    if (!current.contains(milestone)) {
      current.add(milestone);
      await _prefs.setStringList(
        'hp_claimed_milestones_$email',
        current.map((i) => i.toString()).toList(),
      );
    }
  }

  List<CategoryItem> loadCustomCategories() {
    final raw = _prefs.getString(_customCategoriesKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => CategoryItem.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomCategories(List<CategoryItem> categories) async {
    final encoded = jsonEncode(categories.map((c) => c.toJson()).toList());
    await _prefs.setString(_customCategoriesKey, encoded);
  }

  bool loadHasSeenTutorial() {
    return _prefs.getBool(_seenTutorialKey) ?? false;
  }

  Future<void> saveHasSeenTutorial(bool seen) async {
    await _prefs.setBool(_seenTutorialKey, seen);
  }

  bool loadHasSeenHomeWalkthrough() {
    return _prefs.getBool(_seenHomeWalkthroughKey) ?? false;
  }

  Future<void> saveHasSeenHomeWalkthrough(bool seen) async {
    await _prefs.setBool(_seenHomeWalkthroughKey, seen);
  }

  String? loadCachedLeaderboard() {
    return _prefs.getString('hp_cached_leaderboard_v1');
  }

  Future<void> saveCachedLeaderboard(String rawJson) async {
    await _prefs.setString('hp_cached_leaderboard_v1', rawJson);
  }

  String? loadLastDoubleXpAdDate() {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    return _prefs.getString('hp_last_double_xp_ad_$email');
  }

  Future<void> saveLastDoubleXpAdDate(String dateKey) async {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    await _prefs.setString('hp_last_double_xp_ad_$email', dateKey);
  }

  int loadDailyAdTreatCount(String dateKey) {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    return _prefs.getInt('hp_ad_treats_${email}_$dateKey') ?? 0;
  }

  Future<void> incrementDailyAdTreatCount(String dateKey) async {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    final current = loadDailyAdTreatCount(dateKey);
    await _prefs.setInt('hp_ad_treats_${email}_$dateKey', current + 1);
  }

  int loadDailyAdShieldCount(String dateKey) {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    return _prefs.getInt('hp_ad_shield_${email}_$dateKey') ?? 0;
  }

  Future<void> incrementDailyAdShieldCount(String dateKey) async {
    final email = loadActiveSessionUserEmail() ?? 'guest';
    final current = loadDailyAdShieldCount(dateKey);
    await _prefs.setInt('hp_ad_shield_${email}_$dateKey', current + 1);
  }

  String? loadLastAppOpenDate() => _prefs.getString('hp_last_app_open_date');
  Future<void> saveLastAppOpenDate(String dateKey) =>
      _prefs.setString('hp_last_app_open_date', dateKey);

  /// One-key-per-day markers (ad limits, recovery banner) that would
  /// otherwise accumulate forever. Trailing `yyyy-MM-dd` decides staleness.
  static final RegExp _dateScopedKeyPattern = RegExp(
    r'^hp_(?:ad_treats|ad_shield|streak_recovery_shown)_(?:.+)?(\d{4}-\d{2}-\d{2})$',
  );

  /// Removes date-scoped marker keys older than [keepDays]. Runs once per
  /// day from the rollover pass.
  void pruneDateScopedKeys({int keepDays = 7}) {
    final cutoffKey = Habit.formatDate(
      DateTime.now().subtract(Duration(days: keepDays)),
    );
    final stale = _prefs.getKeys().where((key) {
      final match = _dateScopedKeyPattern.firstMatch(key);
      return match != null && match.group(1)!.compareTo(cutoffKey) < 0;
    }).toList();
    for (final key in stale) {
      _prefs.remove(key);
    }
  }

  static const String _syncQueueKey = 'hp_offline_sync_queue_v1';

  List<Map<String, dynamic>> loadSyncQueue() {
    final raw = _prefs.getString(_syncQueueKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSyncQueue(List<Map<String, dynamic>> queue) async {
    final encoded = jsonEncode(queue);
    await _prefs.setString(_syncQueueKey, encoded);
  }

  /// Queues a pending cloud mutation. Snapshots replace older snapshots of
  /// the same row ([id]), so the queue can never grow stale entries that
  /// would undo newer local state when flushed.
  Future<void> enqueueSyncMutation(Map<String, dynamic> mutation) async {
    final queue = loadSyncQueue();
    final id = mutation['id'] ?? mutation['user_id'];
    if (id != null) {
      queue.removeWhere((item) => item['id'] == id || item['user_id'] == id);
    } else if (queue.length >= 50) {
      queue.removeAt(0);
    }
    queue.add(mutation);
    await saveSyncQueue(queue);
  }

  Future<void> clearSyncQueue() async {
    await _prefs.remove(_syncQueueKey);
  }

  /// Removes every stored key belonging to [email]: habits, pet, profile,
  /// milestones, ad caps, rollover markers and any date-scoped keys.
  /// Global preferences (appearance, tutorial flags) are untouched.
  Future<void> deleteUserDataFor(String email) async {
    final cleanEmail = email.toLowerCase().trim();
    final doomed = _prefs
        .getKeys()
        .where((k) => k.contains(cleanEmail))
        .toList();
    for (final key in doomed) {
      await _prefs.remove(key);
    }
    await _secure.removeUserCredentials(cleanEmail);
  }

  /// Wipes every trace of [email] from this device: progress keys, guest
  /// leftovers from a migrated session, session state, pending OTP and
  /// credentials. Other accounts in the users database are untouched.
  Future<void> deleteAccountData(String email) async {
    final cleanEmail = email.toLowerCase().trim();

    await deleteUserDataFor(cleanEmail);

    // Legacy unscoped keys from pre-v5 installs.
    await _prefs.remove(_habitsKey);
    await _prefs.remove(_petKey);
    await _prefs.remove(_profileKey);
    await _prefs.remove(_customCategoriesKey);

    // Guest keys may hold a migrated copy of the deleted progress.
    await _prefs.remove('hp_habits_guest_v5');
    await _prefs.remove('hp_pet_guest_v5');
    await _prefs.remove('hp_profile_guest_v5');
    await _prefs.remove('hp_selected_starter_pet_guest_v5');
    await _prefs.remove('hp_last_rollover_guest');

    // Session, OTP and any queued cloud pushes for the old identity.
    await saveActiveSessionUserEmail(null);
    await saveSessionLastActive(null);
    await savePendingOtp(null);
    await clearSyncQueue();
  }
}
