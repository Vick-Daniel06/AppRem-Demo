import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';

class MigrateAccountFromCloudUsecase {
  final AccountRepository _repository;
  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  MigrateAccountFromCloudUsecase(this._repository);

  Future<Result<Account>> call(String cloudAccountId) async{
    final cleanCloudId = cloudAccountId.trim();

    if(!_uuidRegex.hasMatch(cleanCloudId) || cleanCloudId == _emptyGuid){
      return const Failure(
        'El identificador de cuenta recibido del servidor no es valido'
      );
    }
    //get local account
    final currentResult = await _repository.getCurrentAccount();
    if(currentResult is Failure<Account?>){
      return Failure(currentResult.errorMessage);
    }
    final currentAccount = (currentResult as Success<Account?>).value;
    if(currentAccount == null){
      return const Failure(
        'No existe una cuenta local inicializada para migrar'
      );
    }
    //A, is the first promote
    if(currentAccount.id.toLowerCase() == cleanCloudId.toLowerCase()){
      return Success(currentAccount);
    }
    final updateResult = currentAccount.updateFromServer(cleanCloudId);
    if(updateResult is Failure<Account>){
      return Failure(updateResult.errorMessage);
    }

    final migratedAccount = (updateResult as Success<Account>).value;
    final migrateResult = await _repository.migrateAccountId(
      oldAccountId: currentAccount.id, 
      updatedAccount: migratedAccount
      );
    
    return switch(migrateResult){
      Success() => Success(migratedAccount),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}