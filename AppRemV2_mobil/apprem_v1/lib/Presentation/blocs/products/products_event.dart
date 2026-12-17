
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:equatable/equatable.dart';

sealed class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => [];
}
final class LoadProductsEvent extends ProductsEvent {
  final String? query;

  const LoadProductsEvent({this.query});

  @override
  List<Object?> get props => [query];
}
final class SearchProductsEvent extends ProductsEvent {
  final String query;

  const SearchProductsEvent(this.query);

  @override
  List<Object?> get props => [query];
}
final class CreateProductEvent extends ProductsEvent {
  final String accountId;
  final String name;
  final SaleMethod saleMethod;
  final double? weightKg;
  final double suggestedPrice;
  final String? description;

  const CreateProductEvent({
    required this.accountId,
    required this.name,
    required this.saleMethod,
    this.weightKg,
    required this.suggestedPrice,
    this.description,
  });

  @override
  List<Object?> get props => [
        accountId,
        name,
        saleMethod,
        weightKg,
        suggestedPrice,
        description,
      ];
}
final class UpdateProductEvent extends ProductsEvent {
  final Product currentProduct;
  final String? name;
  final SaleMethod? saleMethod;
  final double? weightKg;
  final double? suggestedPrice;
  final String? description;
  final bool clearWeight;
  final bool clearDescription;

  const UpdateProductEvent({
    required this.currentProduct,
    this.name,
    this.saleMethod,
    this.weightKg,
    this.suggestedPrice,
    this.description,
    this.clearWeight = false,
    this.clearDescription = false,
  });

  @override
  List<Object?> get props => [
        currentProduct,
        name,
        saleMethod,
        weightKg,
        suggestedPrice,
        description,
        clearWeight,
        clearDescription,
      ];
}
final class DeleteProductEvent extends ProductsEvent {
  final Product product;

  const DeleteProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}