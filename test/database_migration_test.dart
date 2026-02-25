import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_forge/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  group('Migration v1 → v2', () {
    test('cached_streaks table is created on upgrade from v1', () async {
      final executor = NativeDatabase.memory(setup: (raw) {
        // Simulate a v1 database: create the 3 original tables manually.
        raw.execute(
          'CREATE TABLE cached_sessions ('
          'id TEXT PRIMARY KEY, user_id TEXT, type TEXT, '
          'duration_minutes INTEGER, xp_earned INTEGER DEFAULT 0, '
          'building_rewarded TEXT, started_at INTEGER, '
          'completed_at INTEGER, synced INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_cities ('
          'id TEXT PRIMARY KEY, user_id TEXT, name TEXT DEFAULT \'My City\', '
          'level INTEGER DEFAULT 1, total_xp INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_buildings ('
          'id TEXT PRIMARY KEY, city_id TEXT, type TEXT, '
          'grid_x INTEGER, grid_y INTEGER, health INTEGER DEFAULT 100'
          ');',
        );
        raw.execute('PRAGMA user_version = 1;');
      });

      final testDb = AppDatabase.forTesting(executor);
      // Trigger migration by running a query.
      final streaks = await testDb.select(testDb.cachedStreaks).get();
      expect(streaks, isEmpty);
      await testDb.close();
    });
  });

  group('Migration v2 → v3', () {
    test('level and upgraded_at columns added to cached_buildings', () async {
      final executor = NativeDatabase.memory(setup: (raw) {
        raw.execute(
          'CREATE TABLE cached_sessions ('
          'id TEXT PRIMARY KEY, user_id TEXT, type TEXT, '
          'duration_minutes INTEGER, xp_earned INTEGER DEFAULT 0, '
          'building_rewarded TEXT, started_at INTEGER, '
          'completed_at INTEGER, synced INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_cities ('
          'id TEXT PRIMARY KEY, user_id TEXT, name TEXT DEFAULT \'My City\', '
          'level INTEGER DEFAULT 1, total_xp INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_buildings ('
          'id TEXT PRIMARY KEY, city_id TEXT, type TEXT, '
          'grid_x INTEGER, grid_y INTEGER, health INTEGER DEFAULT 100'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_streaks ('
          'user_id TEXT PRIMARY KEY, current_streak INTEGER DEFAULT 0, '
          'longest_streak INTEGER DEFAULT 0, last_focus_date INTEGER, '
          'streak_shields INTEGER DEFAULT 0'
          ');',
        );
        raw.execute('PRAGMA user_version = 2;');
      });

      final testDb = AppDatabase.forTesting(executor);
      // Verify upgraded columns exist by inserting a row that uses them.
      await testDb.into(testDb.cachedBuildings).insert(
            CachedBuildingsCompanion.insert(
              id: 'b1',
              cityId: 'c1',
              type: 'house',
              gridX: 0,
              gridY: 0,
              level: Value(3),
              upgradedAt: Value(DateTime.now()),
            ),
          );
      final buildings = await testDb.select(testDb.cachedBuildings).get();
      expect(buildings.first.level, 3);
      expect(buildings.first.upgradedAt, isNotNull);
      await testDb.close();
    });
  });

  group('Migration v3 → v4', () {
    test('pending_move column added to cached_buildings', () async {
      final executor = NativeDatabase.memory(setup: (raw) {
        raw.execute(
          'CREATE TABLE cached_sessions ('
          'id TEXT PRIMARY KEY, user_id TEXT, type TEXT, '
          'duration_minutes INTEGER, xp_earned INTEGER DEFAULT 0, '
          'building_rewarded TEXT, started_at INTEGER, '
          'completed_at INTEGER, synced INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_cities ('
          'id TEXT PRIMARY KEY, user_id TEXT, name TEXT DEFAULT \'My City\', '
          'level INTEGER DEFAULT 1, total_xp INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_buildings ('
          'id TEXT PRIMARY KEY, city_id TEXT, type TEXT, '
          'grid_x INTEGER, grid_y INTEGER, health INTEGER DEFAULT 100, '
          'level INTEGER DEFAULT 1, upgraded_at INTEGER'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_streaks ('
          'user_id TEXT PRIMARY KEY, current_streak INTEGER DEFAULT 0, '
          'longest_streak INTEGER DEFAULT 0, last_focus_date INTEGER, '
          'streak_shields INTEGER DEFAULT 0'
          ');',
        );
        raw.execute('PRAGMA user_version = 3;');
      });

      final testDb = AppDatabase.forTesting(executor);
      await testDb.into(testDb.cachedBuildings).insert(
            CachedBuildingsCompanion.insert(
              id: 'b1',
              cityId: 'c1',
              type: 'house',
              gridX: 0,
              gridY: 0,
              pendingMove: Value(true),
            ),
          );
      final buildings = await testDb.select(testDb.cachedBuildings).get();
      expect(buildings.first.pendingMove, isTrue);
      await testDb.close();
    });
  });

  group('Migration v4 → v5', () {
    test('cached_quests table is created', () async {
      final executor = NativeDatabase.memory(setup: (raw) {
        raw.execute(
          'CREATE TABLE cached_sessions ('
          'id TEXT PRIMARY KEY, user_id TEXT, type TEXT, '
          'duration_minutes INTEGER, xp_earned INTEGER DEFAULT 0, '
          'building_rewarded TEXT, started_at INTEGER, '
          'completed_at INTEGER, synced INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_cities ('
          'id TEXT PRIMARY KEY, user_id TEXT, name TEXT DEFAULT \'My City\', '
          'level INTEGER DEFAULT 1, total_xp INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_buildings ('
          'id TEXT PRIMARY KEY, city_id TEXT, type TEXT, '
          'grid_x INTEGER, grid_y INTEGER, health INTEGER DEFAULT 100, '
          'level INTEGER DEFAULT 1, upgraded_at INTEGER, '
          'pending_move INTEGER DEFAULT 0'
          ');',
        );
        raw.execute(
          'CREATE TABLE cached_streaks ('
          'user_id TEXT PRIMARY KEY, current_streak INTEGER DEFAULT 0, '
          'longest_streak INTEGER DEFAULT 0, last_focus_date INTEGER, '
          'streak_shields INTEGER DEFAULT 0'
          ');',
        );
        raw.execute('PRAGMA user_version = 4;');
      });

      final testDb = AppDatabase.forTesting(executor);
      final quests = await testDb.select(testDb.cachedQuests).get();
      expect(quests, isEmpty);
      await testDb.close();
    });
  });

  group('beforeOpen PRAGMAs', () {
    test('foreign_keys is ON after database opens', () async {
      final result =
          await db.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(result.data['foreign_keys'], 1);
    });
  });
}
