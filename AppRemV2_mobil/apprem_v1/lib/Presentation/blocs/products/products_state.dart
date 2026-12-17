
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:equatable/equatable.dart';

enum ProductStatus { initial, loading, loaded, submitting, error }

class ProductState extends Equatable {
  final ProductStatus status;
  final List<Product> products;
  final String searchQuery;
  final Product? lastCreatedProduct;
  final String? errorMessage;
  final String? successMessage;

  const ProductState({
    this.status = ProductStatus.initial,
    this.products = const [],
    this.searchQuery = '',
    this.lastCreatedProduct,
    this.errorMessage,
    this.successMessage,
  });
  bool get isBusy =>
      status == ProductStatus.loading || status == ProductStatus.submitting;

  ProductState copyWith({
    ProductStatus? status,
    List<Product>? products,
    String? searchQuery,
    Product? lastCreatedProduct,
    String? errorMessage,
    String? successMessage,
  }) {
    return ProductState(
      status: status ?? this.status,
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      lastCreatedProduct: lastCreatedProduct,//Transient fields, clean for default
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

@override
  List<Object?> get props => [
        status,
        products,
        searchQuery,
        lastCreatedProduct,
        errorMessage,
        successMessage,
      ];
}

