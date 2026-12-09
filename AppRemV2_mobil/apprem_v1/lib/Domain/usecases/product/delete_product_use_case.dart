
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';

class DeleteProductUseCase {
  final ProductRepository _repository;
  DeleteProductUseCase(this._repository);

Future<Result<void>> call(Product product) async {
    if (product.deletedAt != null) {
      return const Failure('Este producto ya se encuentra eliminado.');
    }

    return await _repository.deleteProduct(product);
  }
}