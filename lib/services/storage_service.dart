import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import '../core/constants/game_constants.dart';

class StorageService {
  static const String _habitsKey = 'hp_habits_v2';
  static const String _petKey = 'hp_pet_v2';
  static const String _profileKey = 'hp_profile_v2';
  static const String _darkModeKey = 'hp_dark_mode_v2';
  static const String _customCategoriesKey = 'hp_custom_categories_v1';
  static const String _seenTutorialKey = 'hp_seen_tutorial_v1';
  static const String _seenHomeWalkthroughKey = 'hp_seen_home_walkthrough_v1';
  static const String _homeTutorialSeenKey = 'hp_home_tutorial_seen_v1';
  static const String _startOfWeekKey = 'hp_start_of_week_v1'; // 1=Mon,7=Sun
  static const String _streakFreezeKey = 'hp_streak_freeze_v1';
  static const String _usersDatabaseKey = 'hp_users_db_v1';
  static const String _activeUserSessionKey = 'hp_active_session_v1';
  static const String _hasCompletedAuthGateKey = 'hp_completed_auth_gate_v1';

  final SharedPreferences _prefs;

  SharedPreferences get prefs => _prefs;

  StorageService(this._prefs);

  static Future<StorageService> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    // Wipe legacy keys from older demo builds so they never bleed into any accounts
    await prefs.remove('hp_habits_v2');
    await prefs.remove('hp_pet_v2');
    await prefs.remove('hp_profile_v2');
    return StorageService(prefs);
  }

  // Database operations for User Accounts & Credentials
  Map<String, Map<String, dynamic>> loadUsersDatabase() {
    final raw = _prefs.getString(_usersDatabaseKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, Map<String, dynamic>>{};
      decoded.forEach((key, val) {
        if (val is Map<String, dynamic>) {
          result[key.toLowerCase()] = val;
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveUsersDatabase(Map<String, Map<String, dynamic>> db) async {
    final encoded = jsonEncode(db);
    await _prefs.setString(_usersDatabaseKey, encoded);
  }

  String? loadActiveSessionUserEmail() {
    return _prefs.getString(_activeUserSessionKey);
  }

  Future<void> saveActiveSessionUserEmail(String? email) async {
    if (email == null || email.isEmpty) {
      await _prefs.remove(_activeUserSessionKey);
    } else {
      await _prefs.setString(_activeUserSessionKey, email.toLowerCase().trim());
    }
  }

  static const String _sessionLastActiveKey = 'hp_session_last_active_v1';
  static const String _pendingOtpKey = 'hp_pending_otp_v1';

  DateTime? loadSessionLastActive() {
    final raw = _prefs.getString(_sessionLastActiveKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSessionLastActive(DateTime? time) async {
    if (time == null) {
      await _prefs.remove(_sessionLastActiveKey);
    } else {
      await _prefs.setString(_sessionLastActiveKey, time.toIso8601String());
    }
  }

  /// Store pending OTP record for registration verification: {email, code, expiresAt}
  Map<String, dynamic>? loadPendingOtp() {
    final raw = _prefs.getString(_pendingOtpKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> savePendingOtp(Map<String, dynamic>? data) async {
    if (data == null) {
      await _prefs.remove(_pendingOtpKey);
    } else {
      await _prefs.setString(_pendingOtpKey, jsonEncode(data));
    }
  }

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
    await _prefs.setBool('hp_selected_starter_pet_$cleanEmail', false);

    final freshProfile = UserProfile(
      id: 'profile_$cleanEmail',
      username: displayName.trim(),
      countryCode: 'NP',
      totalLifetimeXp: 0,
      streakShields: 0,
      isPro: false,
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
      return decoded
          .map((item) => Habit.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <Habit>[];
    }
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
    } catch (_) {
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

  UserProfile loadProfile() {
    final raw = _prefs.getString(_currentProfileKey);
    if (raw == null || raw.isEmpty) {
      return const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        countryCode: 'NP',
        totalLifetimeXp: 0,
        streakShields: 0,
        isPro: false,
      );
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfile.fromJson(decoded);
    } catch (_) {
      return const UserProfile(
        id: 'user_local_1',
        username: 'Pathfinder',
        countryCode: 'NP',
        totalLifetimeXp: 0,
        streakShields: 0,
        isPro: false,
      );
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final encoded = jsonEncode(profile.toJson());
    await _prefs.setString(_currentProfileKey, encoded);
  }

  String loadThemeMode() {
    final raw = _prefs.getString('${_darkModeKey}_mode');
    if (raw != null && raw.isNotEmpty) return raw;
    if (_prefs.containsKey(_darkModeKey)) {
      return (_prefs.getBool(_darkModeKey) ?? false) ? 'dark' : 'light';
    }
    return 'system';
  }

  Future<void> saveThemeMode(String mode) async {
    await _prefs.setString('${_darkModeKey}_mode', mode);
    if (mode == 'dark') await _prefs.setBool(_darkModeKey, true);
    if (mode == 'light') await _prefs.setBool(_darkModeKey, false);
  }

  bool loadDarkMode() {
    final m = loadThemeMode();
    if (m == 'dark') return true;
    if (m == 'light') return false;
    return false; // resolved by ThemeMode.system in app
  }

  Future<void> saveDarkMode(bool isDark) async {
    await saveThemeMode(isDark ? 'dark' : 'light');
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

  bool loadHomeTutorialSeen() {
    return _prefs.getBool(_homeTutorialSeenKey) ?? false;
  }

  Future<void> saveHomeTutorialSeen(bool seen) async {
    await _prefs.setBool(_homeTutorialSeenKey, seen);
  }

  int loadStartOfWeek() {
    return _prefs.getInt(_startOfWeekKey) ?? DateTime.monday;
  }

  Future<void> saveStartOfWeek(int weekday) async {
    await _prefs.setInt(_startOfWeekKey, weekday);
  }

  bool loadStreakFreeze() {
    return _prefs.getBool(_streakFreezeKey) ?? false;
  }

  Future<void> saveStreakFreeze(bool enabled) async {
    await _prefs.setBool(_streakFreezeKey, enabled);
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

  Future<void> resetAllData() async {
    await _prefs.remove(_habitsKey);
    await _prefs.remove(_petKey);
    await _prefs.remove(_profileKey);
    await _prefs.remove(_darkModeKey);
    await _prefs.remove(_customCategoriesKey);
    await _prefs.remove(_seenTutorialKey);
    await _prefs.remove(_seenHomeWalkthroughKey);
  }

  List<Habit> getDefaultHabits() {
    return <Habit>[];
  }
}
