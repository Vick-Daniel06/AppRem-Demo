
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';

class GetOrCreateAccountUseCase {
  final AccountRepository _repository;

  GetOrCreateAccountUseCase(this._repository);

  Future<Result<Account>> call() async{
    final currentResult = await _repository.getCurrentAccount();

    return switch(currentResult){
      Failure(errorMessage: final msg) => Failure(msg),
      Success(value: final existingAccount) when existingAccount != null =>
      Success(existingAccount),
      Success() => await _createAndSaveInitialAccount(),
    };
  }
  Future<Result<Account>> _createAndSaveInitialAccount() async{
    final createResult = Account.create(companyName: 'Company');

    return switch(createResult){
      Failure(errorMessage: final msg)=> Failure(msg),
      Success(value: final newAccount) => await _persist(newAccount),
    };
  }
  Future<Result<Account>> _persist(Account account) async{
    final saveResult = await _repository.saveAccount(account);
    return switch (saveResult){
      Success() => Success(account),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}