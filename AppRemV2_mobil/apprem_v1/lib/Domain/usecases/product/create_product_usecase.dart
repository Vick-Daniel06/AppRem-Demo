import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';

class CreateProductUsecase {
  final ProductRepository _repository;

  static const  int _minNameLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxDescriptionLength = 300;
  static const String _empytGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  CreateProductUsecase(this._repository);

  Future<Result<Product>> call({
    required String accountId,
    required String name,
    required SaleMethod saleMethod,
    double? weightKg,
    required double suggestedPrice,
    String? description,
  }) async{
    final cleanAccountId = accountId.trim();
    if(!_uuidRegex.hasMatch(cleanAccountId) || cleanAccountId == _empytGuid){
      return const Failure(
        'No hay una cuenta local valida asociada para crear el producto.',
      );
    }
    //Validations name
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), '');
    if(cleanName.isEmpty){
      return const Failure('El nombre del producto no puede estar vacio');
    }
    if(cleanName.length < _minNameLength){
      return const Failure(
        'El nombre del producto debe tener al menos 2 caracteres.'
      );
    }
    if(cleanName.length > _maxNameLength){
      return const Failure(
        'El nombre del producto no puede exceder los 100 caracteres.',
      );
    }
    //Validations number and weigth
    if(!suggestedPrice.isFinite || suggestedPrice < 0){
      return const Failure(
        'El precio sugerido debe ser un monton válido mayor o igual a 0.',
      );
    }
    if(weightKg != null && (!weightKg.isFinite || weightKg <= 0)){
      return const Failure('El presio en kilogramos debe de ser mayor a 0');
    }
    if(saleMethod == SaleMethod.Peso && weightKg == null){
      return const Failure(
        'Debe de expecificar un peso válido para productos vendidos por peso.'
      );
    }

    String? cleanDescription;
    if(description != null){
      final trimmed = description.trim();
      if(trimmed.length > _maxDescriptionLength){
        return const Failure(
          'La descripción no puede exceder los 300 caracteres.',
        );
      }
      if(trimmed.isNotEmpty){
        cleanDescription = trimmed;
      }
    }

    //MAX + 1
    final nextNumberResult = await _repository.getNextIdentificationNumber();
    if(nextNumberResult is Failure<int>){
      return Failure(nextNumberResult.errorMessage);
    }
    final nextNumber = (nextNumberResult as Success<int>).value;

    final createResult = Product.create(
      accountId: cleanAccountId,
      identificationNumber: nextNumber,
      name: cleanName,
      saleMethod: saleMethod,
      weightKg: weightKg,
      suggestedPrice: suggestedPrice,
      description: cleanDescription,
      isSynced: false,
    );
    if(createResult is Failure<Product>){
      return Failure(createResult.errorMessage);
    }
    final newProduct = (createResult as Success<Product>).value;

    final saveResult = await _repository.saveProduct(newProduct);
    return switch (saveResult){
      Success() => Success(newProduct),
      Failure(errorMessage: final msg) => Failure(msg),
    };

  }

}