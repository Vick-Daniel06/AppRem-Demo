import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';

abstract class ProductRepository {
  
  Future<Result<void>> saveProduct(Product product);

  Future<Result<List<Product>>> getProducts();

  Future<Result<void>> updateProduct(Product product);

 Future<Result<void>> deleteProduct(Product product);
 Future<Result<int>> getNextIdentificationNumber();

}