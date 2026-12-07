import 'package:apprem_v1/Data/datasources/user_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/user_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart' as domain;
import 'package:apprem_v1/Domain/respositories_interfaces/user_repository.dart';

class UserRepositoryImpl implements UserRepository{
  final UserLocalDataSource _localDataSource;

  UserRepositoryImpl({required UserLocalDataSource localDataSource})
  : _localDataSource = localDataSource;

@override
  Future<Result<domain.User?>> getCurrentUser() async {
    try {
      final driftUser = await _localDataSource.getActualUser();
      if (driftUser == null) return const Success(null);

      return Success(UserMapper.toEntity(driftUser));
    } catch (e) {
      return Failure('Error al obtener el usuario local: $e');
    }
  }
  @override
  Future<Result<void>> saveUser(domain.User user) async {
    try {
      final companion = UserMapper.toCompanion(user);
      await _localDataSource.saveOrUpdateUser(companion);
      return const Success(null);
    } catch (e) {
      return Failure('Error al guardar el usuario localmente: $e');
    }
  }
  @override
  Future<Result<void>> migrateUserId({
    required String oldUserId,
    required domain.User updatedUser,
  }) async {
    try {
      final companion = UserMapper.toCompanion(updatedUser);
      await _localDataSource.migrateUserId(
        oldUserId: oldUserId,
        newUser: companion,
      );
      return const Success(null);
    } catch (e) {
      return Failure('Error al migrar el identificador de usuario: $e');
    }
  }
}