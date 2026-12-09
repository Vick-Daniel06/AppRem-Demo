import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';

class UpdateProductUsecase {
  final ProductRepository _repository;

  static const int _minNameLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxDescriptionLength = 300;

  UpdateProductUsecase(this._repository);

  Future<Result<Product>> call({
    required Product currentProduct,
    String? name,
    SaleMethod? saleMethod,
    double? weightKg,
    double? suggestedPrice,
    String? description,
    bool clearWeight = false,
    bool clearDescription = false,
  }) async {
    if (currentProduct.deletedAt != null) {
      return const Failure('No se puede editar un producto que ya fue eliminado.');
    }

    String? cleanName;
    if (name != null) {
      final normalized = name.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.isEmpty) {
        return const Failure('El nombre del producto no puede estar vacío.');
      }
      if (normalized.length < _minNameLength) {
        return const Failure(
          'El nombre del producto debe tener al menos 2 caracteres.',
        );
      }
      if (normalized.length > _maxNameLength) {
        return const Failure(
          'El nombre del producto no puede exceder los 100 caracteres.',
        );
      }
      cleanName = normalized;
    }

    if (suggestedPrice != null &&
        (!suggestedPrice.isFinite || suggestedPrice < 0)) {
      return const Failure(
        'El precio sugerido debe ser un monto válido mayor o igual a 0.',
      );
    }

    final effectiveSaleMethod = saleMethod ?? currentProduct.saleMethod;
    if (!clearWeight &&
        weightKg != null &&
        (!weightKg.isFinite || weightKg <= 0)) {
      return const Failure('El peso en kilogramos debe ser mayor a 0.');
    }

    final effectiveWeight =
        clearWeight ? null : (weightKg ?? currentProduct.weightKg);

    if (effectiveSaleMethod == SaleMethod.Peso && effectiveWeight == null) {
      return const Failure(
        'Debe especificar un peso válido para productos vendidos por peso.',
      );
    }

    String? cleanDescription;
    if (!clearDescription && description != null) {
      final trimmed = description.trim();
      if (trimmed.isEmpty) {
        clearDescription = true;
      } else {
        if (trimmed.length > _maxDescriptionLength) {
          return const Failure(
            'La descripción no puede exceder los 300 caracteres.',
          );
        }
        cleanDescription = trimmed;
      }
    }

    // if no have changes
    final effectiveName = cleanName ?? currentProduct.name;
    final effectivePrice = suggestedPrice ?? currentProduct.suggestedPrice;
    final effectiveDescription = clearDescription
        ? null
        : (cleanDescription ?? currentProduct.description);

    if (currentProduct.name == effectiveName &&
        currentProduct.saleMethod == effectiveSaleMethod &&
        currentProduct.weightKg == effectiveWeight &&
        currentProduct.suggestedPrice == effectivePrice &&
        currentProduct.description == effectiveDescription) {
      return Success(currentProduct);
    }

    final updateResult = currentProduct.updateDetails(
      name: effectiveName,
      saleMethod: effectiveSaleMethod,
      weightKg: effectiveWeight,
      suggestedPrice: effectivePrice,
      description: effectiveDescription,
      clearWeight: clearWeight,
      clearDescription: clearDescription,
    );

    if (updateResult is Failure<Product>) {
      return Failure(updateResult.errorMessage);
    }

    final updatedProduct = (updateResult as Success<Product>).value;

    final saveResult = await _repository.updateProduct(updatedProduct);
    return switch (saveResult) {
      Success() => Success(updatedProduct),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}