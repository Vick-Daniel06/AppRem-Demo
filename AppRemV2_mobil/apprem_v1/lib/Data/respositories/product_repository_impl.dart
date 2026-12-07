import 'package:apprem_v1/Data/datasources/product_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/product_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';
import 'package:apprem_v1/Domain/entities/product.dart' as domain;

class ProductRepositoryImpl implements ProductRepository {
  final ProductLocalDataSource _localDataSource;

  ProductRepositoryImpl({required ProductLocalDataSource localDataSource})
  : _localDataSource = localDataSource;

  @override
  Future<Result<List<domain.Product>>> getProducts() async {
    try {
      final driftProducts = await _localDataSource.getProducts();
      final domainProducts =
          driftProducts.map((p) => ProductMapper.toEntity(p)).toList();

      return Success(domainProducts);
    } catch (e) {
      return Failure('Error al cargar el catálogo de productos: $e');
    }
  }

  @override
  Future<Result<void>> saveProduct(domain.Product product) async {
    try {
      final companion = ProductMapper.toCompanion(product);
      await _localDataSource.saveOrUpdateProducts(companion);
      return const Success(null);
    } catch (e) {
      return Failure('Error al guardar el producto localmente: $e');
    }
  }

  @override
  Future<Result<void>> updateProduct(domain.Product product) async {
    return await saveProduct(product);
  }

  @override
  Future<Result<void>> deleteProduct(domain.Product product) async {
    try {
      // Soft Delete
      final deletedResult = product.markAsDeleted();

      return switch (deletedResult) {
        Success(value: final deletedProduct) => await saveProduct(deletedProduct),
        Failure(errorMessage: final msg) => Failure(msg),
      };
    } catch (e) {
      return Failure('Error al eliminar el producto: $e');
    }
  }

  @override
  Future<Result<int>> getNextIdentificationNumber() async {
    try {
      final nextNumber =
          await _localDataSource.getTheNextIdentificationNumber();
      return Success(nextNumber);
    } catch (e) {
      return Failure('Error al calcular el número de producto: $e');
    }
  }


}
