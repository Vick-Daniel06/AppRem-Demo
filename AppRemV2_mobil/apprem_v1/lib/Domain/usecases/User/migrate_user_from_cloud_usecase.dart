import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/user_repository.dart';

class MigrateUserFromCloudUsecase {
  final UserRepository _repository;
  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  MigrateUserFromCloudUsecase(this._repository);

  Future<Result<User>> call({
    required String cloudUserId,
    required String cloudAccountId,
    String? verifiedEmail,
  }) async {
    final cleanUserId = cloudUserId.trim();
    final cleanAccountId = cloudAccountId.trim();
    final cleanEmail = verifiedEmail?.trim().toLowerCase();

    if (!_uuidRegex.hasMatch(cleanUserId) || cleanUserId == _emptyGuid) {
      return const Failure(
        'El identificador de usuario recibido del servidor no es válido.',
      );
    }

    if (!_uuidRegex.hasMatch(cleanAccountId) || cleanAccountId == _emptyGuid) {
      return const Failure(
        'El identificador de cuenta recibido del servidor no es válido.',
      );
    }

    if (cleanEmail != null &&
        cleanEmail.isNotEmpty &&
        !_emailRegex.hasMatch(cleanEmail)) {
      return const Failure(
        'El correo electrónico verificado no tiene un formato válido.',
      );
    }

    // get the local user
    final currentResult = await _repository.getCurrentUser();
    if (currentResult is Failure<User?>) {
      return Failure(currentResult.errorMessage);
    }

    final currentUser = (currentResult as Success<User?>).value;
    if (currentUser == null) {
      return const Failure(
        'No existe un usuario local inicializado para vincular.',
      );
    }

    final sameUser =
        currentUser.id.toLowerCase() == cleanUserId.toLowerCase();
    final sameAccount =
        currentUser.accountId.toLowerCase() == cleanAccountId.toLowerCase();
    final sameEmail = cleanEmail == null || currentUser.email == cleanEmail;

    if (sameUser && sameAccount && sameEmail) {
      return Success(currentUser);
    }

    final updatedResult = currentUser.updateFromServer(
      newId: cleanUserId,
      newAccountId: cleanAccountId,
      verifiedEmail: (cleanEmail != null && cleanEmail.isNotEmpty)
          ? cleanEmail
          : null,
    );

    if (updatedResult is Failure<User>) {
      return Failure(updatedResult.errorMessage);
    }

    final migratedUser = (updatedResult as Success<User>).value;
    final migrateResult = await _repository.migrateUserId(
      oldUserId: currentUser.id,
      updatedUser: migratedUser,
    );

    return switch (migrateResult) {
      Success() => Success(migratedUser),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}