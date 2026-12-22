
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

class Accounts extends Table {
  TextColumn get id => text()(); // UUID v7
  TextColumn get companyName => text().nullable()();
  TextColumn get companyLogoUrl => text().nullable()();
  BoolColumn get isSubscribed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get subscriptionExpiration => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}


class Users extends Table {
  TextColumn get id => text()(); // UUID v7
  TextColumn get accountId => text().customConstraint('NOT NULL REFERENCES accounts(id) ON DELETE CASCADE')();
  TextColumn get userName => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get userSignatureUrl => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Products extends Table {
  TextColumn get id => text()(); // UUID v7
  IntColumn get identificationNumber => integer()(); 
  TextColumn get accountId => text().customConstraint('NOT NULL REFERENCES accounts(id) ON DELETE CASCADE')();
  TextColumn get name => text()();
  TextColumn get saleMethod => text()();
  RealColumn get weightKg => real().nullable()();
  RealColumn get suggestedPrice => real()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()(); // Soft Delete
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Clients extends Table {
  TextColumn get id => text()(); // UUID v7
  TextColumn get accountId => text().customConstraint('NOT NULL REFERENCES accounts(id) ON DELETE CASCADE')();
  IntColumn get identificationNumber => integer()();
  TextColumn get clientName => text()();
  TextColumn get locationClient => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()(); 
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Remissions extends Table {
  TextColumn get id => text()(); // UUID v7
  TextColumn get clientId => text()(); 
  TextColumn get accountId => text().customConstraint('NOT NULL REFERENCES accounts(id) ON DELETE CASCADE')();
  TextColumn get folio => text()();
  DateTimeColumn get creationDate => dateTime()();
  TextColumn get companyNameSnapshot => text()();
  TextColumn get clientNameSnapshot => text()(); // Snapshot protegido
  RealColumn get totalAmount => real()();
  TextColumn get clientSignaturePath => text().nullable()();
  TextColumn get userSignaturePath => text().nullable()();
  TextColumn get companyPhotoPath => text().nullable()();
  TextColumn get fotoEvidenciaPath => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get hmacSignature => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Index> get indexes => [
    Index('remissions_creation_date_idx', 'creation_date')
  ];
}

class DetailLines extends Table {
  TextColumn get id => text()(); // UUID v7
  TextColumn get remissionId => text().customConstraint('NOT NULL REFERENCES remissions(id) ON DELETE CASCADE')();
  TextColumn get productId => text()(); 
  TextColumn get accountId => text().customConstraint('NOT NULL REFERENCES accounts(id) ON DELETE CASCADE')();
  TextColumn get productNameSnapshot => text()(); 
  RealColumn get amount => real()();
  RealColumn get originalSuggestedPrice => real()();
  RealColumn get unitPriceAtThatTime => real()();
  RealColumn get subTotal => real()();
  TextColumn get description => text().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
  TextColumn get hmacSignature => text()();

  @override
  Set<Column> get primaryKey => {id};
}


@DriftDatabase(tables: [Accounts, Users, Products, Clients, Remissions, DetailLines])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
    );
  }
}


LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'apprem_v2.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

