
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';
import 'package:uuid/uuid.dart';

class RemissionLineInput {
  final Product product;
  final double amount;
  final double unitPriceAtThatTime;
  final String? description;

  const RemissionLineInput({
    required this.product,
    required this.amount,
    required this.unitPriceAtThatTime,
    this.description,
  });
}

class CreateRemissionUseCase {
  final RemissionRepository _repository;
  static const String _defaultCompanyName = 'Mi Negocio';
  static const int _maxLineDescriptionLength = 250;
  static final RegExp _allowedImageExt = RegExp(
    r'\.(png|jpg|jpeg)(\?.*)?$',
    caseSensitive: false,
  );
  CreateRemissionUseCase(this._repository);

  Future<Result<Remission>> call({
    required Account account,
    required Client client,
    required List<RemissionLineInput> lines,
    String? clientSignaturePath,
    String? userSignaturePath,
    String? fotoEvidenciaPath,
    String? companyNameOverride,
  }) async {
    // Active client validate
    if (client.deletedAt != null) {
      return const Failure(
        'No se puede crear una remisión para un cliente eliminado.',
      );
    }
    if (client.accountId != account.id) {
      return const Failure(
        'El cliente seleccionado no pertenece a la cuenta activa.',
      );
    }

    // Validate need detailines
    if (lines.isEmpty) {
      return const Failure(
        'Debes agregar al menos un producto a la remisión.',
      );
    }

    // Validate signatures
    final cleanClientSig = clientSignaturePath?.trim();
    if (cleanClientSig == null || !_allowedImageExt.hasMatch(cleanClientSig)) {
      return const Failure(
        'La firma del cliente es obligatoria y debe ser una imagen PNG o JPG.',
      );
    }

    String? cleanUserSig;
    if(userSignaturePath != null && userSignaturePath.isNotEmpty){
      final trimmed = userSignaturePath.trim();
      if(!_allowedImageExt.hasMatch(trimmed)){
        return const Failure(
          'La firma del vendedor debe de ser una imagen PNG y JPG.'
        );
      }
      cleanUserSig = trimmed;
    }

    String? cleanEvidencePath;
    if (fotoEvidenciaPath != null && fotoEvidenciaPath.trim().isNotEmpty) {
      final trimmed = fotoEvidenciaPath.trim();
      if (!_allowedImageExt.hasMatch(trimmed)) {
        return const Failure(
          'La foto de evidencia debe ser una imagen válida PNG o JPG.',
        );
      }
      cleanEvidencePath = trimmed;
    }

    final rawCompanyName =
        (companyNameOverride ?? account.companyName ?? '').trim();
    final companyNameSnapshot =
        rawCompanyName.isEmpty ? _defaultCompanyName : rawCompanyName;

    final remissionId = const Uuid().v7();

    final detailEntities = <DetailLine>[];
    for (final item in lines) {
      if (item.product.deletedAt != null) {
        return Failure(
          'El producto "${item.product.name}" fue eliminado y no puede agregarse.',
        );
      }
      if (item.product.accountId != account.id) {
        return Failure(
          'El producto "${item.product.name}" no pertenece a la cuenta activa.',
        );
      }

      String? cleanDesc;
      if (item.description != null) {
        final trimmed = item.description!.trim();
        if (trimmed.length > _maxLineDescriptionLength) {
          return Failure(
            'La nota del producto "${item.product.name}" no puede exceder los 250 caracteres.',
          );
        }
        if (trimmed.isNotEmpty) cleanDesc = trimmed;
      }

      final lineResult = DetailLine.create(
        remissionId: remissionId,
        productId: item.product.id,
        accountId: account.id,
        productNameSnapshot: item.product.name,
        amount: item.amount,
        originalSuggestedPrice: item.product.suggestedPrice,
        unitPriceAtThatTime: item.unitPriceAtThatTime,
        description: cleanDesc,
        isSynced: false,
      );

      if (lineResult is Failure<DetailLine>) {
        return Failure(lineResult.errorMessage);
      }

      detailEntities.add((lineResult as Success<DetailLine>).value);
    }

    final folioResult = await _repository.getNextFolio();
    if (folioResult is Failure<int>) {
      return Failure(folioResult.errorMessage);
    }
    final nextFolioNumber = (folioResult as Success<int>).value;
    final formattedFolio = nextFolioNumber.toString().padLeft(4, '0');

    final remissionResult = Remission.create(
      id: remissionId,
      clientId: client.id,
      accountId: account.id,
      folio: formattedFolio,
      companyNameSnapshot: companyNameSnapshot,
      clientNameSnapshot: client.clientName,
      clientSignaturePath: cleanClientSig,
      userSignaturePath: cleanUserSig,
      companyPhotoPath: account.companyLogoUrl,
      fotoEvidenciaPath: cleanEvidencePath,
      isSynced: false,
      details: detailEntities,
    );

    if (remissionResult is Failure<Remission>) {
      return Failure(remissionResult.errorMessage);
    }

    final newRemission = (remissionResult as Success<Remission>).value;

    final saveResult = await _repository.saveRemission(newRemission);
    return switch (saveResult) {
      Success() => Success(newRemission),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}