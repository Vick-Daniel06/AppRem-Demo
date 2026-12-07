import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

abstract class AccountLocalDataSource {
  //local operations(Day 1)
  Future<db.Account?> getActualAccount ();
  Future<void> saveOrupdateAccount(db.AccountsCompanion companion);

  //critical operation V2: Account recovery
  Future<void>cascadeMigrateAccountId({
    required String oldAccountId,
    required db.AccountsCompanion newAccount,
  });
}

class AccountLocalDataSourceImpl implements AccountLocalDataSource{
  final db.AppDatabase _dataBase;
  AccountLocalDataSourceImpl(this._dataBase);

  //Get local actual Account(null only the first day)
  @override
  Future<db.Account?>getActualAccount() async{
    return await (_dataBase.select(_dataBase.accounts)..limit(1)).getSingleOrNull();
  }
  //UPSERT, create the account at the firts day or update propieties
  @override
  Future<void>saveOrupdateAccount(db.AccountsCompanion companion) async{
    await _dataBase.into(_dataBase.accounts).insertOnConflictUpdate(companion);
  }
  /// TRANSACCIÓN ATÓMICA (Recuperación de Cuenta):
  /// 1. Inserta el nuevo registro en Accounts con el AccountId oficial de C#.
  /// 2. Reasigna la FK accountId en Users, Products, Clients, Remissions y DetailLines.
  /// 3. Elimina la cuenta temporal antigua (ya sin registros hijos apuntándole).
  @override
  Future<void> cascadeMigrateAccountId({
    required String oldAccountId,
    required db.AccountsCompanion newAccount
  }) async{
    final newAccountId = newAccount.id.value;

    if(oldAccountId == newAccountId){
      await saveOrupdateAccount(newAccount);
      return;
    }
    //Insert or update account to the cloud
    await _dataBase.into(_dataBase.accounts).insertOnConflictUpdate(newAccount);

    //migrate forage key in all tables 
    await(_dataBase.update(_dataBase.users)
      ..where((tbl)=> tbl.accountId.equals(oldAccountId))
    ).write(db.UsersCompanion(accountId: Value(newAccountId)));

    await (_dataBase.update(_dataBase.products)
            ..where((tbl) => tbl.accountId.equals(oldAccountId)))
          .write(db.ProductsCompanion(accountId: Value(newAccountId)));

      await (_dataBase.update(_dataBase.clients)
            ..where((tbl) => tbl.accountId.equals(oldAccountId)))
          .write(db.ClientsCompanion(accountId: Value(newAccountId)));

      await (_dataBase.update(_dataBase.remissions)
            ..where((tbl) => tbl.accountId.equals(oldAccountId)))
          .write(db.RemissionsCompanion(accountId: Value(newAccountId)));

      await (_dataBase.update(_dataBase.detailLines)
            ..where((tbl) => tbl.accountId.equals(oldAccountId)))
          .write(db.DetailLinesCompanion(accountId: Value(newAccountId)));
      //Delate ol account
      await (_dataBase.delete(_dataBase.accounts)..where((tbl) => tbl.id.equals(oldAccountId))).go();
  }
}