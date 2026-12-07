import 'package:apprem_v1/Domain/core/result.dart';
import 'package:drift/drift.dart';
import 'package:apprem_v1/Domain/entities/product.dart' as domain;
import 'package:apprem_v1/Data/database/app_database.dart' as drift;

class ProductMapper{
//Drift(SQL) to Entity of Domain
static domain.Product toEntity(drift.Product driftProduct){
  //Convert the String to Enum
  final saleMethod = domain.SaleMethod.values.firstWhere(
    (e) => e.name == driftProduct.saleMethod,
    orElse: ()=> domain.SaleMethod.Unidad, 
  );
  final result = domain.Product.create(
    id: driftProduct.id,
    identificationNumber: driftProduct.identificationNumber,
    accountId: driftProduct.accountId, 
    name: driftProduct.name, 
    saleMethod: saleMethod,
    weightKg: driftProduct.weightKg, 
    suggestedPrice: driftProduct.suggestedPrice,
    description: driftProduct.description,
    updatedAt: driftProduct.updatedAt,
    deletedAt: driftProduct.deletedAt,
    isSynced: driftProduct.isSynced,
    );
if (result is Success<domain.Product>) {
      return result.value;
    } else {
      throw FormatException('Error de integridad en BD: ${(result as Failure).errorMessage}');
    }
}
//Entity to Domain to Companion Draft
 static drift.ProductsCompanion toCompanion(domain.Product entity){
  return drift.ProductsCompanion(
      id: Value(entity.id),
      accountId: Value(entity.accountId),
      identificationNumber: Value(entity.identificationNumber),
      name: Value(entity.name),
      saleMethod: Value(entity.saleMethod.name),
      weightKg: Value(entity.weightKg),
      suggestedPrice: Value(entity.suggestedPrice),
      description: Value(entity.description),
      updatedAt: Value(entity.updatedAt),
      deletedAt: Value(entity.deletedAt),
      isSynced: Value(entity.isSynced),
  );
 }


}