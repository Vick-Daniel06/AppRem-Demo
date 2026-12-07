import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

abstract class ClientLocalDataSource{
  //local operations
  Future<List<db.Client>> getClients ();
  Future<void> saveOrUpdateClients(db.ClientsCompanion companion);
  Future<int>getTheNextIdentificationNumber();
  //Sync operations puch/pull
  Future<List<db.Client>>getPendingSyncItems({int? limit});
  Future<void>markAsSynchronized(List<String> clientsIds);
  Future<void>saveBatchFromServer(List<db.ClientsCompanion> companions);
}

class ClientLocalDataSourceImpl implements ClientLocalDataSource{
  final db.AppDatabase _database;
  ClientLocalDataSourceImpl(this._database);

  //get all Clients active
  @override
  Future<List<db.Client>>getClients() async{
    return await (_database.select(_database.clients)
    ..where((tbl) => tbl.deletedAt.isNull())
    ..orderBy([(tbl)=> OrderingTerm.asc(tbl.identificationNumber)])
    ).get();
  }
  //UPSERT, if is a new add and if dont't Update
  @override
  Future<void> saveOrUpdateClients(db.ClientsCompanion companion)async{
    await _database.into(_database.clients).insertOnConflictUpdate(companion);
  }
  @override
  Future<int> getTheNextIdentificationNumber() async {
    final maxExp = _database.clients.identificationNumber.max();
    final query = _database.selectOnly(_database.clients)..addColumns([maxExp]);
    final row = await query.getSingleOrNull();
    final currentMax = row?.read(maxExp) ?? 0;
    return currentMax + 1;
  }
  //PUSH, get all clients with isSynce = false
  @override
  Future<List<db.Client>> getPendingSyncItems({int? limit}) async{
    final query = _database.select(_database.clients)
    ..where((tbl) => tbl.isSynced.equals(false))
    ..orderBy([(tbl)=> OrderingTerm.asc(tbl.updatedAt)]);

    if(limit != null){
      query.limit(limit);
    }
    return await query.get();
  }
  //isSynce = true
  @override
  Future<void>markAsSynchronized(List<String> clientsIds) async{
    if(clientsIds.isEmpty) return;

    await (_database.update(_database.clients)
    ..where((tbl) => tbl.id.isIn(clientsIds)))
    .write(const db.ClientsCompanion(isSynced: Value(true)));
  }
  //PULL, insert o update Clients from de batch of de server
  @override
  Future<void>saveBatchFromServer(List<db.ClientsCompanion> companions) async{
    if(companions.isEmpty) return;

    await _database.batch((batch){
      batch.insertAllOnConflictUpdate(_database.clients, companions);
    });
  }
}