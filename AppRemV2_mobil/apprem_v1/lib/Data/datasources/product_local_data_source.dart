import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:apprem_v1/Data/mappers/product_mapper.dart';
import 'package:drift/drift.dart';

abstract class ProductLocalDataSource {
  //Local operations
 Future<List<db.Product>> getProducts();
 Future<void> saveOrUpdateProducts(db.ProductsCompanion companion);
 Future<int>getTheNextIdentificationNumber();
 //Sync operations puch/pull
 Future<List<db.Product>> getPendingSyncItems({int? limit});
 Future<void>markAsSynchronized(List<String> productIds);
 Future<void>saveBatchFromServer(List<db.ProductsCompanion>companions);

}
class ProductLocalDataSourceImpl implements ProductLocalDataSource{
  final db.AppDatabase _database;
  ProductLocalDataSourceImpl(this._database);

  @override
  Future<List<db.Product>> getProducts() async{
    return await (_database.select(_database.products)
    ..where((tbl) => tbl.deletedAt.isNull())
    ..orderBy([(tbl) => OrderingTerm.asc(tbl.identificationNumber)])).get();
  }

  @override
  Future<void> saveOrUpdateProducts(db.ProductsCompanion companion) async{
    await _database.into(_database.products)
    .insertOnConflictUpdate(companion);
  }

  @override
  Future<int>getTheNextIdentificationNumber() async{
    final maxExp = _database.products.identificationNumber.max();
    final query = _database.selectOnly(_database.products)..addColumns([maxExp]);
    final row = await query.getSingleOrNull();
    final currentMax = row?.read(maxExp) ?? 0;
    return currentMax + 1;
  }
  //Retrieve ALL records where isSynced == false
  @override
  Future<List<db.Product>> getPendingSyncItems({int? limit}) async{
    final query = _database.select(_database.products)
    ..where((tbl) => tbl.isSynced.equals(false))
    ..orderBy([(tbl)=> OrderingTerm.asc(tbl.updatedAt)]);

    if(limit != null){
      query.limit(limit);
    }
    return await query.get();
  }
  @override
  Future<void> markAsSynchronized(List<String> productIds) async{
    if(productIds.isEmpty) return;

    await (_database.update(_database.products)
    ..where((tbl) => tbl.id.isIn(productIds))
    ).write(const db.ProductsCompanion(isSynced: Value(true)));
  }
  //Bulk insert or update the downloaded products
  @override
  Future<void>saveBatchFromServer(List<db.ProductsCompanion> companion) async{
    if(companion.isEmpty) return;

    await _database.batch((batch){
      batch.insertAllOnConflictUpdate(_database.products, companion);
    });
  }
}