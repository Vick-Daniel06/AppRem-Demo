import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/usecases/product/create_product_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/delete_product_use_case.dart';
import 'package:apprem_v1/Domain/usecases/product/get_products_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/update_product_usecase.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_event.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductBloc extends Bloc<ProductsEvent, ProductState> {
  final GetProductsUsecase _getProducts;
  final CreateProductUsecase _createProduct;
  final UpdateProductUsecase _updateProduct;
  final DeleteProductUseCase _deleteProduct;

  ProductBloc({
    required GetProductsUsecase getProducts,
    required CreateProductUsecase createProduct,
    required UpdateProductUsecase updateProduct,
    required DeleteProductUseCase deleteProduct,
  })  : _getProducts = getProducts,
        _createProduct = createProduct,
        _updateProduct = updateProduct,
        _deleteProduct = deleteProduct,
        super(const ProductState()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<SearchProductsEvent>(_onSearchProducts);
    on<CreateProductEvent>(_onCreateProduct);
    on<UpdateProductEvent>(_onUpdateProduct);
    on<DeleteProductEvent>(_onDeleteProduct);
  }
  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final effectiveQuery = event.query ?? state.searchQuery;
    emit(state.copyWith(
      status: ProductStatus.loading,
      searchQuery: effectiveQuery,
    ));

    final result = await _getProducts(query: effectiveQuery);

    switch (result) {
      case Success(value: final products):
        emit(state.copyWith(
          status: ProductStatus.loaded,
          products: products,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ProductStatus.error,
          errorMessage: msg,
        ));
    }
  }
  Future<void> _onSearchProducts(
    SearchProductsEvent event,
    Emitter<ProductState> emit,
  ) async {
    final result = await _getProducts(query: event.query);

    switch (result) {
      case Success(value: final products):
        emit(state.copyWith(
          status: ProductStatus.loaded,
          products: products,
          searchQuery: event.query,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ProductStatus.error,
          searchQuery: event.query,
          errorMessage: msg,
        ));
    }
  }
Future<void> _onCreateProduct(
    CreateProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting));

    final createResult = await _createProduct(
      accountId: event.accountId,
      name: event.name,
      saleMethod: event.saleMethod,
      weightKg: event.weightKg,
      suggestedPrice: event.suggestedPrice,
      description: event.description,
    );

    if (createResult is Failure<Product>) {
      emit(state.copyWith(
        status: ProductStatus.error,
        errorMessage: createResult.errorMessage,
      ));
      return;
    }

    final newProduct = (createResult as Success<Product>).value;

    final listResult = await _getProducts(query: state.searchQuery);
    final updatedList = switch (listResult) {
      Success(value: final list) => list,
      Failure() => [...state.products, newProduct],
    };

    emit(state.copyWith(
      status: ProductStatus.loaded,
      products: updatedList,
      lastCreatedProduct: newProduct,
      successMessage: 'Producto guardado correctamente.',
    ));
  }
  Future<void> _onUpdateProduct(
    UpdateProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting));

    final updateResult = await _updateProduct(
      currentProduct: event.currentProduct,
      name: event.name,
      saleMethod: event.saleMethod,
      weightKg: event.weightKg,
      suggestedPrice: event.suggestedPrice,
      description: event.description,
      clearWeight: event.clearWeight,
      clearDescription: event.clearDescription,
    );

    if (updateResult is Failure<Product>) {
      emit(state.copyWith(
        status: ProductStatus.error,
        errorMessage: updateResult.errorMessage,
      ));
      return;
    }

    final updatedProduct = (updateResult as Success<Product>).value;

    final listResult = await _getProducts(query: state.searchQuery);
    final updatedList = switch (listResult) {
      Success(value: final list) => list,
      Failure() => state.products
          .map((p) => p.id == updatedProduct.id ? updatedProduct : p)
          .toList(),
    };

    emit(state.copyWith(
      status: ProductStatus.loaded,
      products: updatedList,
      successMessage: 'Producto actualizado correctamente.',
    ));
  }

  Future<void> _onDeleteProduct(
    DeleteProductEvent event,
    Emitter<ProductState> emit,
  ) async {
    emit(state.copyWith(status: ProductStatus.submitting));

    final deleteResult = await _deleteProduct(event.product);

    switch (deleteResult) {
      case Success():
        final updatedList =
            state.products.where((p) => p.id != event.product.id).toList();
        emit(state.copyWith(
          status: ProductStatus.loaded,
          products: updatedList,
          successMessage: 'Producto eliminado del catálogo.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ProductStatus.error,
          errorMessage: msg,
        ));
    }
  }
}