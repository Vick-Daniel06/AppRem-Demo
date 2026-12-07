import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/user.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/user_repository.dart';

class UpdateUserProfileUsecase {
  final UserRepository _repository;
  static const int _minNameLength = 2;
  static const int _maxNameLength = 100;
  static final RegExp _allowedImageExt = RegExp(
    r'\.(png|jpg|jpeg)(\?.*)?$',
    caseSensitive: false,
  );

  UpdateUserProfileUsecase(this._repository);

  Future<Result<User>> call({
    String? userName,
    String? userSignatureUrl,
    bool clearUserName = false,
    bool clearSignature = false,
  }) async {
    String? cleanName;
    if (!clearUserName && userName != null) {
      final normalized = userName.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.isEmpty) {
        clearUserName = true;
      } else {
        if (normalized.length < _minNameLength) {
          return const Failure(
            'El nombre del usuario debe tener al menos 2 caracteres.',
          );
        }
        if (normalized.length > _maxNameLength) {
          return const Failure(
            'El nombre del usuario no puede exceder los 100 caracteres.',
          );
        }
        cleanName = normalized;
      }
    }

    String? cleanSignature;
    if (!clearSignature && userSignatureUrl != null) {
      final trimmedSignature = userSignatureUrl.trim();
      if (trimmedSignature.isNotEmpty) {
        if (!_allowedImageExt.hasMatch(trimmedSignature)) {
          return const Failure(
            'La firma debe ser una imagen válida en formato PNG o JPG.',
          );
        }
        cleanSignature = trimmedSignature;
      }
    }

    final currentResult = await _repository.getCurrentUser();
    if (currentResult is Failure<User?>) {
      return Failure(currentResult.errorMessage);
    }

    final currentUser = (currentResult as Success<User?>).value;
    if (currentUser == null) {
      return const Failure(
        'No se encontró un perfil de usuario local para actualizar.',
      );
    }

    final effectiveName =
        clearUserName ? null : (cleanName ?? currentUser.userName);
    final effectiveSignature =
        clearSignature ? null : (cleanSignature ?? currentUser.userSignatureUrl);

    if (currentUser.userName == effectiveName &&
        currentUser.userSignatureUrl == effectiveSignature) {
      return Success(currentUser);
    }

    final updatedUser = currentUser.copyWith(
      userName: cleanName,
      userSignatureUrl: cleanSignature,
      clearUserName: clearUserName,
      clearSignature: clearSignature,
      isSynced: false,
    );

    final saveResult = await _repository.saveUser(updatedUser);
    return switch (saveResult) {
      Success() => Success(updatedUser),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
  
}