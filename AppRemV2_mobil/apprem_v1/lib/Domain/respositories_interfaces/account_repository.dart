
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';

abstract class AccountRepository {
  Future<Result<Account?>> getCurrentAccount();
  Future<Result<void>> saveAccount(Account account);
  Future<Result<void>> migrateAccountId({
    required String oldAccountId,
    required Account updatedAccount,
  });
}