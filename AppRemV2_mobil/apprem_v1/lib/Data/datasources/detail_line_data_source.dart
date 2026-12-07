import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

abstract class DetailLineDataSource {
  //Reading 
  Future<List<db.DetailLine>>getLinesByRemission(String remissionId);
  Future<List<db.DetailLine>>getLinesByRemissions(List<String> remissionIds);

  //Writing(designed to be executed within the Remission transaction)
  Future<void>saveOrUpdateLines(List<db.DetailLinesCompanion> companions);
  Future<void>synceLinesOfRemission(String remissionId, List<db.DetailLinesCompanion> companions);

  //confirm Push
  Future<void>markAsSynchronizedViaRemissions(List<String> remissionIds);

}

class DetailLineDataSourceImpl implements DetailLineDataSource{
  final db.AppDatabase _database;
  DetailLineDataSourceImpl(this._database);

  //Get all especific lines of a remission
  @override
  Future<List<db.DetailLine>>getLinesByRemission(String remissionId) async{
    return await(_database.select(_database.detailLines)
    ..where((tbl) => tbl.remissionId.equals(remissionId))
    ).get();
  }
  //Retrieve the line items from multiple referrals in a single query.
  @override
  Future<List<db.DetailLine>>getLinesByRemissions(List<String> remissionIds) async{
    if(remissionIds.isEmpty) return[];
    
    return await (_database.select(_database.detailLines)
      ..where((tbl) => tbl.remissionId.isIn(remissionIds))
    ).get();
  }
  //UPSERT Insert or update multiple rows in a single operation
  @override
  Future<void> saveOrUpdateLines(List<db.DetailLinesCompanion> companions) async{
    if(companions.isEmpty) return;

    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(_database.detailLines, companions);
    });
  }
 
 @override
 Future<void>synceLinesOfRemission(String remissionId, List<db.DetailLinesCompanion> companions) async{
  final idsVigentes = companions
  .where((c) => c.id.present)
  .map((c) => c.id.value)
  .toList();
  //Delete physic
  await (_database.delete(_database.detailLines)
    ..where((tbl){
      final belongsToRemission = tbl.remissionId.equals(remissionId);
      if(idsVigentes.isEmpty) return belongsToRemission;
      return belongsToRemission & tbl.id.isNotIn(idsVigentes);
    })).go();
  await saveOrUpdateLines(companions);
 }
 //Mark all lines isSynced = true
 @override
 Future<void>markAsSynchronizedViaRemissions(List<String>remissionIds) async{
  if(remissionIds.isEmpty) return;

  await (_database.update(_database.detailLines)
    ..where((tbl) => tbl.remissionId.isIn(remissionIds))
  ).write(const db.DetailLinesCompanion(isSynced: Value(true)));
 }

}