import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart';

abstract class UserRepository {
  Future<Result<User?>> getCurrentUser();
  Future<Result<void>> saveUser(User user);
  Future<Result<void>> migrateUserId({
    required String oldUserId,
    required User updatedUser,
  });
}