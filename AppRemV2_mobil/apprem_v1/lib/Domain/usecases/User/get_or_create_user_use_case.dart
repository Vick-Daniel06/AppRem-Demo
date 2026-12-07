import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/user_repository.dart';

class GetOrCreateUserUseCase {
  final UserRepository _repository;
  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  GetOrCreateUserUseCase(this._repository);
  
  Future<Result<User>> call({required String accountId}) async {
    final cleanAccountId = accountId.trim();

    if (!_uuidRegex.hasMatch(cleanAccountId) || cleanAccountId == _emptyGuid) {
      return const Failure(
        'Se requiere un identificador de cuenta válido para inicializar al usuario.',
      );
    }

    final currentResult = await _repository.getCurrentUser();

    return switch (currentResult) {
      Failure(errorMessage: final msg) => Failure(msg),
      Success(value: final existingUser) when existingUser != null =>
        Success(existingUser),
      Success() => await _createAndSaveInitialUser(cleanAccountId),
    };
  }

  Future<Result<User>> _createAndSaveInitialUser(String accountId) async {
    final createResult = User.create(accountId: accountId);

    return switch (createResult) {
      Failure(errorMessage: final msg) => Failure(msg),
      Success(value: final newUser) => await _persist(newUser),
    };
  }

  Future<Result<User>> _persist(User user) async {
    final saveResult = await _repository.saveUser(user);

    return switch (saveResult) {
      Success() => Success(user),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}