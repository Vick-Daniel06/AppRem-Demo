import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

abstract class UserLocalDataSource {
  //locals operations
  Future<db.User?> getActualUser();
  Future<void> saveOrUpdateUser(db.UsersCompanion companion);

  //Sync Operations
  Future<db.User?> getPendingSyncItems();
  Future<void> markAsSynchronized(String userId);
  Future<void>migrateUserId({
    required String oldUserId,
    required db.UsersCompanion newUser,
  });
}

class UserLocalDataSourceImpl implements UserLocalDataSource{
  final db.AppDatabase _database;
  UserLocalDataSourceImpl(this._database);

  //Get the actual local user(null if is the first day)
  @override
  Future<db.User?>getActualUser() async{
    return await (_database.select(_database.users)..limit(1))
    .getSingleOrNull();
  }
  //UPSERT create a new user in the first day or update prop
  @override
  Future<void>saveOrUpdateUser(db.UsersCompanion companion) async{
    await _database.into(_database.users).insertOnConflictUpdate(companion);
  }
  //PUSH retorn the user profile if have pending changes
  @override
  Future<db.User?>getPendingSyncItems() async{
    return await(_database.select(_database.users)
    ..where((tbl)=> tbl.isSynced.equals(false))
    ..limit(1)
    ).getSingleOrNull();
  }
  @override
  Future<void>markAsSynchronized(String userrId) async{
    await (_database.update(_database.users)
    ..where((tbl) => tbl.id.equals(userrId)))
    .write(const db.UsersCompanion(isSynced: Value(true)));
  }

  //Replace the LocalUserId with the official UserId from the JWT.
  @override
  Future<void>migrateUserId({
    required String oldUserId,
    required db.UsersCompanion newUser,
  })async{
    final newUserId = newUser.id.value;

    if(oldUserId == newUserId){
      await saveOrUpdateUser(newUser);
      return;
    }

    await _database.transaction(() async{
      await _database.into(_database.users).insertOnConflictUpdate(newUser);

      await (_database.delete(_database.users)..where((tbl)=> tbl.id.equals(oldUserId))).go();
    });
  }
}