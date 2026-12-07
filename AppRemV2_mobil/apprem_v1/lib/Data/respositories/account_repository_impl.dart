
import 'package:apprem_v1/Data/datasources/account_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/account_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';
import 'package:apprem_v1/Domain/entities/account.dart' as domain;

class AccountRepositoryImpl implements AccountRepository {
  final AccountLocalDataSource _localDataSource;
  AccountRepositoryImpl({required AccountLocalDataSource localDataSource})
  : _localDataSource = localDataSource ;

  @override
  Future<Result<domain.Account?>> getCurrentAccount() async{
    try{
      final driftAccount = await _localDataSource.getActualAccount();
      if(driftAccount == null) return const Success(null);

      return Success(AccountMapper.toEntity(driftAccount));
    } catch(e){
      return Failure('Error al obtener la cuenta local: $e');
    }
  }
  @override
  Future<Result<void>> saveAccount(domain.Account account) async{
    try{
      final companion = AccountMapper.toCompanion(account);
      await _localDataSource.saveOrupdateAccount(companion);
      return const Success(null);
    }catch(e){
      return Failure('Error al guardar la cuenta localmente: $e');
    }
  }

  @override
  Future<Result<void>>migrateAccountId({
    required String oldAccountId,
    required domain.Account updatedAccount,
  }) async{
    try{
      final companion = AccountMapper.toCompanion(updatedAccount);
      await _localDataSource.cascadeMigrateAccountId(oldAccountId: oldAccountId, newAccount: companion);
      return Success(null);
    }catch(e){
      return Failure('Error al migrag el identificador de cuenta: $e');
    }
  }
}