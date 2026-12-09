import 'package:apprem_v1/Domain/core/result.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

enum SaleMethod {Unidad, Peso, Metro}

class Product extends Equatable
{
final String id;
  final int identificationNumber;
  final String accountId;
  final String name;
  final SaleMethod saleMethod;
  final double? weightKg;
  final double suggestedPrice;
  final String? description;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isSynced;

  const Product._({
    required this.id,
    required this.identificationNumber,
    required this.accountId,
    required this.name,
    required this.saleMethod,
    this.weightKg,
    required this.suggestedPrice,
    this.description,
    required this.updatedAt,
    this.deletedAt,
    required this.isSynced,
  });

  // Factory Method Rich
  static Result<Product> create({
    String? id, 
    int identificationNumber = 0,
    required String accountId,
    required String name,
    required SaleMethod saleMethod,
    double? weightKg,
    required double suggestedPrice,
    String? description,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool isSynced = false,
  }) {
    if (name.trim().isEmpty) {
      return const Failure('El nombre del producto no puede estar vacío.');
    }
    if (suggestedPrice < 0) {
      return const Failure('El precio sugerido no puede ser negativo.');
    }
    if (saleMethod == SaleMethod.Peso && (weightKg == null || weightKg <= 0)) {
      return const Failure('Debe especificar un peso válido para productos vendidos por peso.');
    }

    return Success(Product._(
      id: id ?? const Uuid().v7(),
      identificationNumber: identificationNumber,
      accountId: accountId,
      name: name,
      saleMethod: saleMethod,
      weightKg: weightKg,
      suggestedPrice: suggestedPrice,
      description: description,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
      deletedAt: deletedAt,
      isSynced: isSynced,
    ));
  }


  Result<Product> markAsDeleted() {
    if(deletedAt != null){
      return const Failure('Este producto ya se encuentra eliminado');
    }
    final nowUtc = DateTime.now().toUtc();
    return Success(Product._(
      id: id,
      identificationNumber: identificationNumber,
      accountId: accountId,
      name: name,
      saleMethod: saleMethod,
      weightKg: weightKg,
      suggestedPrice: suggestedPrice,
      description: description,
      updatedAt: nowUtc,
      deletedAt: nowUtc,
      isSynced: false, 
    ));
  }
  Result<Product> updateDetails({
    String? name,
    SaleMethod? saleMethod,
    double? weightKg,
    double? suggestedPrice,
    String? description,
    bool clearWeight = false,
    bool clearDescription = false,
  }){
    if(deletedAt != null){
      return const Failure('No se puede editar un producto eliminado');
    }
    return Product.create(
      id: id,
      identificationNumber: identificationNumber,
      accountId: accountId,
      name: name ?? this.name,
      saleMethod: saleMethod ?? this.saleMethod,
      weightKg: clearWeight ? null : (weightKg ?? this.weightKg),
      suggestedPrice: suggestedPrice ?? this.suggestedPrice,
      description:
          clearDescription ? null : (description ?? this.description),
      updatedAt: DateTime.now().toUtc(),
      deletedAt: deletedAt,
      isSynced: false,
    );
  }
  
    Product copyWith({
    String? name,
    SaleMethod? saleMethod,
    double? weightKg,
    double? suggestedPrice,
    String? description,
    bool? isSynced,
  }) {
    return Product._(
      id: id,
      identificationNumber: identificationNumber,
      accountId: accountId,
      name: name ?? this.name,
      saleMethod: saleMethod ?? this.saleMethod,
      weightKg: weightKg ?? this.weightKg,
      suggestedPrice: suggestedPrice ?? this.suggestedPrice,
      description: description ?? this.description,
      updatedAt: DateTime.now(),
      deletedAt: deletedAt,
      isSynced: isSynced ?? false,
    );
  }

  @override
  List<Object?> get props => [id, identificationNumber, accountId, name, saleMethod, weightKg, suggestedPrice, description, updatedAt, deletedAt, isSynced];
}