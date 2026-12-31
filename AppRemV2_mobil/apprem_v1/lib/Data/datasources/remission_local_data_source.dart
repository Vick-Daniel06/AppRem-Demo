import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:apprem_v1/Data/datasources/detail_line_data_source.dart';
import 'package:apprem_v1/Data/mappers/remission_mapper.dart';
import 'package:apprem_v1/Data/mappers/detail_line_mapper.dart';
import 'package:drift/drift.dart';

//record to return a shipment note paired with its line items
typedef RemissionWithDetailsRow =({
  db.Remission remission,
  List<db.DetailLine>details,
});
//batch operations PULL
typedef RemissionWithDetailsCompanion =({
  db.RemissionsCompanion remission,
  List<db.DetailLinesCompanion> details
});

abstract class RemissionLocalDataSource {
  //local oprations
  Future<void>saveOrUpdateRemission(db.RemissionsCompanion remission, List<db.DetailLinesCompanion> details);
  Future<List<RemissionWithDetailsRow>> getPaginatedHistory({required int limit, required int offset});
  Future<RemissionWithDetailsRow?> getRemissionById(String id);
  Future<int>getTheNextFolio();
  Future<List<RemissionWithDetailsRow>> searchRemissions({
    required String query,
    required int limit,
    required int offset,
  });
  //Sync operations(push, pull)
  Future<List<RemissionWithDetailsRow>>getPendingSyncItems({int? limit});
  Future<void>markAsSynchronized(List<String> remissionIds);
  Future<void>saveBatchFromServer(List<RemissionWithDetailsCompanion> lote);
}

class RemissionLocalDataSourceImpl implements RemissionLocalDataSource{
  final db.AppDatabase _database;
  final DetailLineDataSource _detailLineDataSource;

  RemissionLocalDataSourceImpl(this._database, this._detailLineDataSource);

  //transaction UPSERT
  @override
  Future<void> saveOrUpdateRemission(db.RemissionsCompanion remission, List<db.DetailLinesCompanion> details) async{
    await _database.transaction(() async{
      await _database
      .into(_database.remissions)
      .insertOnConflictUpdate(remission);

      await _detailLineDataSource.synceLinesOfRemission(remission.id.value, details);
    });
  }
  //Historial pagionated
  @override
  Future<List<RemissionWithDetailsRow>> getPaginatedHistory({required int limit, required int offset}) async{
    final remission = await (_database.select(_database.remissions)
    ..orderBy([(tbl) => OrderingTerm.desc(tbl.creationDate)])
    ..limit(limit, offset: offset)
    ).get();
    return _attachLinesInBatch(remission);
  }
  @override
  Future<RemissionWithDetailsRow?>getRemissionById(String id) async{
    final remission = await (_database.select(_database.remissions)
      ..where((tbl)=> tbl.id.equals(id))
    ).getSingleOrNull();
    if(remission == null) return null;

    final details = await _detailLineDataSource.getLinesByRemission(remission.id);
    return (remission: remission, details: details);
  }
  //Converted the string to int
  @override
  Future<int>getTheNextFolio() async{
    const maxFolioExp = CustomExpression<int>('MAX(CAST(folio AS INTEGER))');
    final query = _database.selectOnly(_database.remissions)
    ..addColumns([maxFolioExp]);

    final row = await query.getSingleOrNull();
    final currentMax = row?.read(maxFolioExp) ?? 0;
    return currentMax + 1;
  }
@override
  Future<List<RemissionWithDetailsRow>> searchRemissions({
    required String query,
    required int limit,
    required int offset,
  }) async {
    final cleanQuery = query.trim().toLowerCase();

    final selectQuery = _database.select(_database.remissions)
      ..where(
        (t) =>
            t.folio.lower().contains(cleanQuery) |
            t.clientNameSnapshot.lower().contains(cleanQuery),
      )
      ..orderBy([
        (t) => OrderingTerm(
              expression: t.creationDate,
              mode: OrderingMode.desc,
            ),
      ])
      ..limit(limit, offset: offset);

    final remissionRows = await selectQuery.get();
    if (remissionRows.isEmpty) return [];

    return await _attachLinesInBatch(remissionRows);
  }
  //Push, get all remisison with isSynced == false
  @override
  Future<List<RemissionWithDetailsRow>>getPendingSyncItems({int? limit}) async{
    final query = _database.select(_database.remissions)
    ..where((tbl)=> tbl.isSynced.equals(false))
    ..orderBy([(tbl)=> OrderingTerm.asc(tbl.updatedAt)]);

    if(limit != null){
      query.limit(limit);
    }
    final pendingRemissions = await query.get();
    return _attachLinesInBatch(pendingRemissions);
  }

  //Push, mark isSynced = true in remissions and her detailsLines
  @override
  Future<void>markAsSynchronized(List<String> remissionIds) async{
    if(remissionIds.isEmpty) return;
    await _database.transaction(() async{
      await(_database.update(_database.remissions)
      ..where((tbl) => tbl.id.isIn(remissionIds))
      ).write(const db.RemissionsCompanion(isSynced: Value(true)));

      await _detailLineDataSource.markAsSynchronizedViaRemissions(remissionIds);
    });
  }

  //Pull, Save/update the downloaded delivery notes in a single transaction
  @override
  Future<void> saveBatchFromServer(List<RemissionWithDetailsCompanion> lote) async{
    if(lote.isEmpty)return;

    await _database.transaction(() async{
      for(final item in lote){
        await _database.into(_database.remissions).insertOnConflictUpdate(item.remission);

        await _detailLineDataSource.synceLinesOfRemission(item.remission.id.value, item.details);
      }
    });
  }

  //groups the rows retrieved in a single SELECT statement into memory
  Future<List<RemissionWithDetailsRow>> _attachLinesInBatch(
    List<db.Remission> remissions,
  ) async {
    if (remissions.isEmpty) return [];

    final ids = remissions.map((r) => r.id).toList();
    final allLines =
        await _detailLineDataSource.getLinesByRemissions(ids);

    final linesByRemissionId = <String, List<db.DetailLine>>{};
    for (final line in allLines) {
      linesByRemissionId.putIfAbsent(line.remissionId, () => []).add(line);
    }

    return remissions
        .map(
          (r) => (
            remission: r,
            details: linesByRemissionId[r.id] ?? const <db.DetailLine>[],
          ),
        )
        .toList();
  }
}