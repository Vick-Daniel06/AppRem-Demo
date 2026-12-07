import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart' as domain;
import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

class AccountMapper {
  static domain.Account toEntity(db.Account driftAccount) {
    final result = domain.Account.create(
      id: driftAccount.id,
      companyName: driftAccount.companyName,
      companyLogoUrl: driftAccount.companyLogoUrl,
      isSubscribed: driftAccount.isSubscribed,
      subscriptionExpiration: driftAccount.subscriptionExpiration,
      createdAt: driftAccount.createdAt,
      updatedAt: driftAccount.updatedAt,
      isSynced: driftAccount.isSynced,
    );

    return switch (result) {
      Success(value: final account) => account,
      Failure(errorMessage: final msg) =>
        throw FormatException('Error de integridad en tabla Accounts: $msg'),
    };
  }

  static db.AccountsCompanion toCompanion(domain.Account entity){
    return db.AccountsCompanion(
      id: Value(entity.id),
      companyName: Value(entity.companyName),
      companyLogoUrl: Value(entity.companyLogoUrl),
      isSubscribed: Value(entity.isSubscribed),
      subscriptionExpiration: Value(entity.subscriptionExpiration),
      createdAt: Value(entity.createdAt),
      updatedAt: Value(entity.updatedAt),
      isSynced: Value(entity.isSynced), 
    );
  }
}