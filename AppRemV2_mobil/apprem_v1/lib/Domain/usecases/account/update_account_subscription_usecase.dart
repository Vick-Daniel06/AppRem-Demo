import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';

class UpdateAccountSubscriptionUsecase {
  final AccountRepository _repository;
  UpdateAccountSubscriptionUsecase(this._repository);

  Future<Result<Account>> call({
    required bool isSubscribed,
    DateTime? expirationDate,
  }) async{
    final nowUtc = DateTime.now().toUtc();
    final expirationUtc = expirationDate?.toUtc();

    if(isSubscribed){
      if(expirationUtc == null){
        return const Failure(
          'Se requiere una fecha de expiración para activar la suscripción',
        );
      }
      if(!expirationUtc.isAfter(nowUtc)){
        return const Failure('La fecha de expiración proporcionada ya venció.');
      }
    }

    final currentResult = await _repository.getCurrentAccount();
    if(currentResult is Failure<Account?>){
      return Failure(currentResult.errorMessage);
    }
    final currentAccount = (currentResult as Success<Account?>).value;
    if(currentAccount == null){
      return const Failure('No se encontró una cuenta local activa.');
    }

    final updateAccount = currentAccount.copyWith(
      isSubscribed: isSubscribed,
      subscriptionExpiration: expirationUtc,
      isSynced: currentAccount.isSynced,
    );

    final saveResult = await _repository.saveAccount(updateAccount);
    return switch(saveResult){
      Success() => Success(updateAccount),
      Failure(errorMessage: final msg)=> Failure(msg),
    };
  }
}