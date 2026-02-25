import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'app_database.g.dart';

// ── Tables ──────────────────────────────────────────────────

class CachedSessions extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get type => text()();
  IntColumn get durationMinutes => integer()();
  IntColumn get xpEarned => integer().withDefault(const Constant(0))();
  TextColumn get buildingRewarded => text().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class CachedCities extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text().withDefault(const Constant('My City'))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  IntColumn get totalXp => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

class CachedBuildings extends Table {
  TextColumn get id => text()();
  TextColumn get cityId => text()();
  TextColumn get type => text()();
  IntColumn get gridX => integer()();
  IntColumn get gridY => integer()();
  IntColumn get health => integer().withDefault(const Constant(100))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  DateTimeColumn get upgradedAt => dateTime().nullable()();
  BoolColumn get pendingMove =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class CachedQuests extends Table {
  TextColumn get userId => text()();
  TextColumn get questId => text()();
  BoolColumn get completed =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get claimed =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {userId, questId};
}

class CachedStreaks extends Table {
  TextColumn get userId => text()();
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  IntColumn get longestStreak => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastFocusDate => dateTime().nullable()();
  IntColumn get streakShields => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {userId};
}

// ── Database ────────────────────────────────────────────────

@DriftDatabase(tables: [
  CachedSessions,
  CachedCities,
  CachedBuildings,
  CachedStreaks,
  CachedQuests,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Constructor for tests — pass `NativeDatabase.memory()` directly.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 6;

  // Schema history:
  // v1: CachedSessions, CachedCities, CachedBuildings
  // v2: Added CachedStreaks table
  // v3: Added CachedBuildings.level, CachedBuildings.upgradedAt
  // v4: Added CachedBuildings.pendingMove
  // v5: Added CachedQuests table
  // v6: Added indexes on userId, cityId, synced columns

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // v1 → v2: added CachedStreaks table
          if (from < 2) {
            await m.createTable(cachedStreaks);
          }
          // v2 → v3: added level + upgradedAt to CachedBuildings
          if (from < 3) {
            await m.addColumn(cachedBuildings, cachedBuildings.level);
            await m.addColumn(cachedBuildings, cachedBuildings.upgradedAt);
          }
          // v3 → v4: added pendingMove to CachedBuildings
          if (from < 4) {
            await m.addColumn(cachedBuildings, cachedBuildings.pendingMove);
          }
          // v4 → v5: added CachedQuests table
          if (from < 5) {
            await m.createTable(cachedQuests);
          }
          // v5 → v6: added indexes for frequent queries
          if (from < 6) {
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON cached_sessions(user_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_sessions_synced ON cached_sessions(synced);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_cities_user_id ON cached_cities(user_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_buildings_city_id ON cached_buildings(city_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_quests_user_id ON cached_quests(user_id);',
            );
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA journal_mode=WAL;');
          await customStatement('PRAGMA foreign_keys=ON;');

          // Ensure indexes exist (idempotent for fresh installs)
          if (details.wasCreated) {
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON cached_sessions(user_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_sessions_synced ON cached_sessions(synced);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_cities_user_id ON cached_cities(user_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_buildings_city_id ON cached_buildings(city_id);',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_quests_user_id ON cached_quests(user_id);',
            );
          }
        },
      );

  // ── Sessions ──

  Future<void> insertSession(CachedSessionsCompanion session) =>
      into(cachedSessions).insertOnConflictUpdate(session);

  Future<List<CachedSession>> getUnsyncedSessions() =>
      (select(cachedSessions)..where((s) => s.synced.equals(false))).get();

  Future<void> markSessionSynced(String sessionId) =>
      (update(cachedSessions)..where((s) => s.id.equals(sessionId)))
          .write(const CachedSessionsCompanion(synced: Value(true)));

  // ── City ──

  Future<void> cacheCity(CachedCitiesCompanion city) =>
      into(cachedCities).insertOnConflictUpdate(city);

  Future<CachedCity?> getCachedCity(String userId) =>
      (select(cachedCities)..where((c) => c.userId.equals(userId)))
          .getSingleOrNull();

  // ── Buildings ──

  Future<void> cacheBuildingsForCity(
    String cityId,
    List<CachedBuildingsCompanion> buildings,
  ) async {
    await transaction(() async {
      await (delete(cachedBuildings)..where((b) => b.cityId.equals(cityId)))
          .go();
      for (final b in buildings) {
        await into(cachedBuildings).insert(b);
      }
    });
  }

  Future<List<CachedBuilding>> getCachedBuildings(String cityId) =>
      (select(cachedBuildings)..where((b) => b.cityId.equals(cityId))).get();

  // ── Streaks ──

  Future<void> cacheStreak(CachedStreaksCompanion streak) =>
      into(cachedStreaks).insertOnConflictUpdate(streak);

  Future<CachedStreak?> getCachedStreak(String userId) =>
      (select(cachedStreaks)..where((s) => s.userId.equals(userId)))
          .getSingleOrNull();

  // ── Quests ──

  Future<void> cacheQuest(CachedQuestsCompanion quest) =>
      into(cachedQuests).insertOnConflictUpdate(quest);

  Future<List<CachedQuest>> getCachedQuests(String userId) =>
      (select(cachedQuests)..where((q) => q.userId.equals(userId))).get();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'focus_forge.sqlite'));
    return NativeDatabase(file, setup: (db) {
      if (kDebugMode) {
        final result = db.select('PRAGMA user_version;');
        final storedVersion = result.first.values.first as int;
        if (storedVersion > 6) {
          // Schema downgraded during dev — wipe and recreate.
          for (final table in db.select(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%';",
          )) {
            db.execute('DROP TABLE IF EXISTS "${table['name']}";');
          }
          db.execute('PRAGMA user_version = 0;');
        }
      }
    });
  });
}

// ── Provider ────────────────────────────────────────────────

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});
