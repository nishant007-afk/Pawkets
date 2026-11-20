import '../models/habit.dart';
import '../models/pet.dart';
import '../models/user_profile.dart';
import 'storage_service.dart';

/// Persistence boundary decoupling Riverpod providers from SharedPreferences.
/// Allows swapping in a SQLite/Drift backend without touching UI or providers.
abstract class HabitRepository {
  List<Habit> loadHabits();
  Future<void> saveHabits(List<Habit> habits);

  Pet loadPet();
  Future<void> savePet(Pet pet);

  UserProfile loadProfile();
  Future<void> saveProfile(UserProfile profile);
}

class StorageHabitRepository implements HabitRepository {
  final StorageService _storage;

  const StorageHabitRepository(this._storage);

  @override
  List<Habit> loadHabits() => _storage.loadHabits();

  @override
  Future<void> saveHabits(List<Habit> habits) => _storage.saveHabits(habits);

  @override
  Pet loadPet() => _storage.loadPet();

  @override
  Future<void> savePet(Pet pet) => _storage.savePet(pet);

  @override
  UserProfile loadProfile() => _storage.loadProfile();

  @override
  Future<void> saveProfile(UserProfile profile) =>
      _storage.saveProfile(profile);
}
