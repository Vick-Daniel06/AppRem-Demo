
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/account_repository.dart';

class UpdateAccountProfileUseCase {
  final AccountRepository _repository;
  static const int _minNameLength =2;
  static const int _maxNameLength = 100;
  static final RegExp _allowedImageExt = RegExp(
    r'\.(png|jpg|jpeg)(\?.*)?$',
    caseSensitive: false,
  );

  UpdateAccountProfileUseCase(this._repository);

  Future<Result<Account>> call({
    required String companyName,
    String? companyLogoUrl,
    bool clearCompanyName = false,
    bool clearLogo = false,
  }) async{
    String? cleanName;
    if (!clearCompanyName && companyName != null) {
      final normalized = companyName.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.isEmpty) {
        clearCompanyName = true;
      } else {
        if (normalized.length < _minNameLength) {
          return const Failure(
            'El nombre del negocio debe tener al menos 2 caracteres.',
          );
        }
        if (normalized.length > _maxNameLength) {
          return const Failure(
            'El nombre del negocio no puede exceder los 100 caracteres.',
          );
        }
        cleanName = normalized;
      }
    }
    String? cleanLogo;
    if (!clearLogo && companyLogoUrl != null) {
      final trimmedLogo = companyLogoUrl.trim();
      if (trimmedLogo.isNotEmpty) {
        if (!_allowedImageExt.hasMatch(trimmedLogo)) {
          return const Failure(
            'El logotipo debe ser una imagen válida en formato PNG o JPG.',
          );
        }
        cleanLogo = trimmedLogo;
      }
    }
    //Verify if the account already exist in de DB
    final currentResult = await _repository.getCurrentAccount();
    if(currentResult is Failure<Account?>){
      return Failure(currentResult.errorMessage);
    }
    final currentAccount = (currentResult as Success<Account?>).value;
    if(currentAccount == null){
      return const Failure(
        'No se encontró una cuenta local activa para actualizar'
      );
    }
    final effectiveName =
        clearCompanyName ? null : (cleanName ?? currentAccount.companyName);
    final effectiveLogo =
        clearLogo ? null : (cleanLogo ?? currentAccount.companyLogoUrl);

    if (currentAccount.companyName == effectiveName &&
        currentAccount.companyLogoUrl == effectiveLogo) {
      return Success(currentAccount);
    }
    final updateAccount = currentAccount.copyWith(
      companyName: cleanName,
      companyLogoUrl: cleanLogo,
      clearCompanyName: clearCompanyName,
      clearLogo: clearLogo,
      isSynced: false,
    );

    final saveResult = await _repository.saveAccount(updateAccount);
    return switch (saveResult){
      Success() => Success(updateAccount),
      Failure(errorMessage: final msg)=> Failure(msg),
    };
  }
}