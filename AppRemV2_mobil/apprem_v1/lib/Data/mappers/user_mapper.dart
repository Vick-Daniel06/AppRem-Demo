import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart' as domain;
import 'package:drift/drift.dart';

class UserMapper {
static domain.User toEntity(db.User driftUser) {
    final result = domain.User.create(
      id: driftUser.id,
      accountId: driftUser.accountId,
      userName: driftUser.userName,
      email: driftUser.email,
      userSignatureUrl: driftUser.userSignatureUrl,
      createdAt: driftUser.createdAt,
      updatedAt: driftUser.updatedAt,
      isSynced: driftUser.isSynced,
    );

    return switch (result) {
      Success(value: final user) => user,
      Failure(errorMessage: final msg) =>
        throw FormatException('Error de integridad en tabla Users: $msg'),
    };
  }
  static db.UsersCompanion toCompanion(domain.User entity) {
    return db.UsersCompanion(
      id: Value(entity.id),
      accountId: Value(entity.accountId),
      userName: Value(entity.userName),
      email: Value(entity.email),
      userSignatureUrl: Value(entity.userSignatureUrl),
      createdAt: Value(entity.createdAt),
      updatedAt: Value(entity.updatedAt),
      isSynced: Value(entity.isSynced),
    );
  }
}