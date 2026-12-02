import 'package:drift/drift.dart';

part 'app_database.g.dart';

class VaultRecords extends Table {
  TextColumn get collection => text()();
  TextColumn get recordId => text()();
  TextColumn get sealedPayload => text()();
  @override
  Set<Column> get primaryKey => {collection, recordId};
}

@DriftDatabase(tables: [VaultRecords])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);
  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA secure_delete = ON');
    },
  );
}
