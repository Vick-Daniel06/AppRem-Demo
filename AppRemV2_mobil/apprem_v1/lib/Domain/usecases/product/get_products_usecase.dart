import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';

class GetProductsUsecase {
  final ProductRepository _repository;
  GetProductsUsecase(this._repository);

  Future<Result<List<Product>>>call ({String? query}) async{
    final result = await _repository.getProducts();
    if(result is Failure<List<Product>>){
      return Failure(result.errorMessage);
    }

    final products = (result as Success<List<Product>>).value;
    final cleanQuery = query?.trim().toLowerCase() ?? '';
     if(cleanQuery.isEmpty){
      return Success(products);
     }

     final filtered = products.where((p){
      final matchsName = p.name.toLowerCase().contains(cleanQuery);
      final matchesNumber = p.identificationNumber.toString().contains(cleanQuery);
      return matchsName || matchesNumber;
     }).toList();

     return Success(filtered);
  }
}