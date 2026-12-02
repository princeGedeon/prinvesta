// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $VaultRecordsTable extends VaultRecords
    with TableInfo<$VaultRecordsTable, VaultRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _collectionMeta = const VerificationMeta(
    'collection',
  );
  @override
  late final GeneratedColumn<String> collection = GeneratedColumn<String>(
    'collection',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordIdMeta = const VerificationMeta(
    'recordId',
  );
  @override
  late final GeneratedColumn<String> recordId = GeneratedColumn<String>(
    'record_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sealedPayloadMeta = const VerificationMeta(
    'sealedPayload',
  );
  @override
  late final GeneratedColumn<String> sealedPayload = GeneratedColumn<String>(
    'sealed_payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [collection, recordId, sealedPayload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('collection')) {
      context.handle(
        _collectionMeta,
        collection.isAcceptableOrUnknown(data['collection']!, _collectionMeta),
      );
    } else if (isInserting) {
      context.missing(_collectionMeta);
    }
    if (data.containsKey('record_id')) {
      context.handle(
        _recordIdMeta,
        recordId.isAcceptableOrUnknown(data['record_id']!, _recordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_recordIdMeta);
    }
    if (data.containsKey('sealed_payload')) {
      context.handle(
        _sealedPayloadMeta,
        sealedPayload.isAcceptableOrUnknown(
          data['sealed_payload']!,
          _sealedPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sealedPayloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {collection, recordId};
  @override
  VaultRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultRecord(
      collection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}collection'],
      )!,
      recordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_id'],
      )!,
      sealedPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sealed_payload'],
      )!,
    );
  }

  @override
  $VaultRecordsTable createAlias(String alias) {
    return $VaultRecordsTable(attachedDatabase, alias);
  }
}

class VaultRecord extends DataClass implements Insertable<VaultRecord> {
  final String collection;
  final String recordId;
  final String sealedPayload;
  const VaultRecord({
    required this.collection,
    required this.recordId,
    required this.sealedPayload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['collection'] = Variable<String>(collection);
    map['record_id'] = Variable<String>(recordId);
    map['sealed_payload'] = Variable<String>(sealedPayload);
    return map;
  }

  VaultRecordsCompanion toCompanion(bool nullToAbsent) {
    return VaultRecordsCompanion(
      collection: Value(collection),
      recordId: Value(recordId),
      sealedPayload: Value(sealedPayload),
    );
  }

  factory VaultRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultRecord(
      collection: serializer.fromJson<String>(json['collection']),
      recordId: serializer.fromJson<String>(json['recordId']),
      sealedPayload: serializer.fromJson<String>(json['sealedPayload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'collection': serializer.toJson<String>(collection),
      'recordId': serializer.toJson<String>(recordId),
      'sealedPayload': serializer.toJson<String>(sealedPayload),
    };
  }

  VaultRecord copyWith({
    String? collection,
    String? recordId,
    String? sealedPayload,
  }) => VaultRecord(
    collection: collection ?? this.collection,
    recordId: recordId ?? this.recordId,
    sealedPayload: sealedPayload ?? this.sealedPayload,
  );
  VaultRecord copyWithCompanion(VaultRecordsCompanion data) {
    return VaultRecord(
      collection: data.collection.present
          ? data.collection.value
          : this.collection,
      recordId: data.recordId.present ? data.recordId.value : this.recordId,
      sealedPayload: data.sealedPayload.present
          ? data.sealedPayload.value
          : this.sealedPayload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultRecord(')
          ..write('collection: $collection, ')
          ..write('recordId: $recordId, ')
          ..write('sealedPayload: $sealedPayload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(collection, recordId, sealedPayload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultRecord &&
          other.collection == this.collection &&
          other.recordId == this.recordId &&
          other.sealedPayload == this.sealedPayload);
}

class VaultRecordsCompanion extends UpdateCompanion<VaultRecord> {
  final Value<String> collection;
  final Value<String> recordId;
  final Value<String> sealedPayload;
  final Value<int> rowid;
  const VaultRecordsCompanion({
    this.collection = const Value.absent(),
    this.recordId = const Value.absent(),
    this.sealedPayload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultRecordsCompanion.insert({
    required String collection,
    required String recordId,
    required String sealedPayload,
    this.rowid = const Value.absent(),
  }) : collection = Value(collection),
       recordId = Value(recordId),
       sealedPayload = Value(sealedPayload);
  static Insertable<VaultRecord> custom({
    Expression<String>? collection,
    Expression<String>? recordId,
    Expression<String>? sealedPayload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (collection != null) 'collection': collection,
      if (recordId != null) 'record_id': recordId,
      if (sealedPayload != null) 'sealed_payload': sealedPayload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultRecordsCompanion copyWith({
    Value<String>? collection,
    Value<String>? recordId,
    Value<String>? sealedPayload,
    Value<int>? rowid,
  }) {
    return VaultRecordsCompanion(
      collection: collection ?? this.collection,
      recordId: recordId ?? this.recordId,
      sealedPayload: sealedPayload ?? this.sealedPayload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (collection.present) {
      map['collection'] = Variable<String>(collection.value);
    }
    if (recordId.present) {
      map['record_id'] = Variable<String>(recordId.value);
    }
    if (sealedPayload.present) {
      map['sealed_payload'] = Variable<String>(sealedPayload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultRecordsCompanion(')
          ..write('collection: $collection, ')
          ..write('recordId: $recordId, ')
          ..write('sealedPayload: $sealedPayload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $VaultRecordsTable vaultRecords = $VaultRecordsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [vaultRecords];
}

typedef $$VaultRecordsTableCreateCompanionBuilder =
    VaultRecordsCompanion Function({
      required String collection,
      required String recordId,
      required String sealedPayload,
      Value<int> rowid,
    });
typedef $$VaultRecordsTableUpdateCompanionBuilder =
    VaultRecordsCompanion Function({
      Value<String> collection,
      Value<String> recordId,
      Value<String> sealedPayload,
      Value<int> rowid,
    });

class $$VaultRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $VaultRecordsTable> {
  $$VaultRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sealedPayload => $composableBuilder(
    column: $table.sealedPayload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $VaultRecordsTable> {
  $$VaultRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordId => $composableBuilder(
    column: $table.recordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sealedPayload => $composableBuilder(
    column: $table.sealedPayload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $VaultRecordsTable> {
  $$VaultRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get collection => $composableBuilder(
    column: $table.collection,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordId =>
      $composableBuilder(column: $table.recordId, builder: (column) => column);

  GeneratedColumn<String> get sealedPayload => $composableBuilder(
    column: $table.sealedPayload,
    builder: (column) => column,
  );
}

class $$VaultRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VaultRecordsTable,
          VaultRecord,
          $$VaultRecordsTableFilterComposer,
          $$VaultRecordsTableOrderingComposer,
          $$VaultRecordsTableAnnotationComposer,
          $$VaultRecordsTableCreateCompanionBuilder,
          $$VaultRecordsTableUpdateCompanionBuilder,
          (
            VaultRecord,
            BaseReferences<_$AppDatabase, $VaultRecordsTable, VaultRecord>,
          ),
          VaultRecord,
          PrefetchHooks Function()
        > {
  $$VaultRecordsTableTableManager(_$AppDatabase db, $VaultRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> collection = const Value.absent(),
                Value<String> recordId = const Value.absent(),
                Value<String> sealedPayload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultRecordsCompanion(
                collection: collection,
                recordId: recordId,
                sealedPayload: sealedPayload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String collection,
                required String recordId,
                required String sealedPayload,
                Value<int> rowid = const Value.absent(),
              }) => VaultRecordsCompanion.insert(
                collection: collection,
                recordId: recordId,
                sealedPayload: sealedPayload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VaultRecordsTable, VaultRecord>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $VaultRecordsTable,
                    VaultRecord
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VaultRecordsTable,
      VaultRecord,
      $$VaultRecordsTableFilterComposer,
      $$VaultRecordsTableOrderingComposer,
      $$VaultRecordsTableAnnotationComposer,
      $$VaultRecordsTableCreateCompanionBuilder,
      $$VaultRecordsTableUpdateCompanionBuilder,
      (
        VaultRecord,
        BaseReferences<_$AppDatabase, $VaultRecordsTable, VaultRecord>,
      ),
      VaultRecord,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VaultRecordsTableTableManager get vaultRecords =>
      $$VaultRecordsTableTableManager(_db, _db.vaultRecords);
}
