import 'dart:async';

import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_event.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_state.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:apprem_v1/Presentation/widgets/product_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Catálogo de productos con búsqueda local, alta, edición y Soft Delete.
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      context.read<ProductBloc>().add(SearchProductsEvent(value.trim()));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<ProductBloc>().add(const SearchProductsEvent(''));
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<ProductBloc>();
    final pending = bloc.stream
        .firstWhere(
          (s) =>
              s.status == ProductStatus.loaded ||
              s.status == ProductStatus.error,
        )
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
    bloc.add(LoadProductsEvent(query: _searchController.text.trim()));
    await pending;
  }

  Future<void> _openForm({Product? product}) async {
    FocusScope.of(context).unfocus();
    await ProductFormSheet.show(
      context,
      initialProduct: product,
      productBloc: context.read<ProductBloc>(),
    );
  }

  Future<void> _confirmDelete(Product product) async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '¿Eliminar ${product.name}?',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'Este producto dejará de aparecer en nuevas remisiones, pero tus notas anteriores quedarán intactas.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    context.read<ProductBloc>().add(DeleteProductEvent(product));
  }

  @override
  Widget build(BuildContext context) {
    final hasSearchText = _searchController.text.trim().isNotEmpty;

    return BlocConsumer<ProductBloc, ProductState>(
      listenWhen: (prev, curr) =>
          (prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null) ||
          (prev.successMessage != curr.successMessage &&
              curr.successMessage != null),
      listener: (context, state) {
        if (state.errorMessage != null) {
          AppFeedback.showError(context, state.errorMessage!);
        } else if (state.successMessage != null) {
          AppFeedback.showSuccess(context, state.successMessage!);
        }
      },
      builder: (context, state) {
        final isInitialLoading =
            (state.status == ProductStatus.initial ||
                state.status == ProductStatus.loading) &&
            state.products.isEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Productos'),
            bottom: state.isBusy && state.products.isNotEmpty
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(3),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: AppColors.petrolLight,
                      color: AppColors.petrolAccent,
                    ),
                  )
                : const PreferredSize(
                    preferredSize: Size.fromHeight(1),
                    child: Divider(height: 1),
                  ),
          ),
          floatingActionButton: FloatingActionButton(
            tooltip: 'Nuevo producto',
            onPressed: state.isBusy ? null : () => _openForm(),
            child: const Icon(Icons.add_rounded, size: 28),
          ),
          body: Column(
            children: [
              // Barra de búsqueda local fija
              Container(
                color: AppColors.surfaceWhite,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  12,
                  AppSpacing.screenHorizontal,
                  12,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Buscar producto o #...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: hasSearchText
                        ? IconButton(
                            tooltip: 'Limpiar búsqueda',
                            onPressed: _clearSearch,
                            icon: const Icon(Icons.close_rounded, size: 20),
                          )
                        : null,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _buildBody(
                  state: state,
                  isInitialLoading: isInitialLoading,
                  hasQuery:
                      hasSearchText || state.searchQuery.trim().isNotEmpty,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required ProductState state,
    required bool isInitialLoading,
    required bool hasQuery,
  }) {
    if (isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.products.isEmpty) {
      if (hasQuery) {
        return EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'Sin productos que coincidan con tu búsqueda',
          subtitle: 'Intenta con otro nombre o número de identificación.',
          actionLabel: 'Limpiar búsqueda',
          actionIcon: Icons.clear_rounded,
          onAction: _clearSearch,
        );
      }

      return EmptyStateView(
        icon: Icons.inventory_2_outlined,
        title: 'Aún no tienes productos registrados',
        subtitle: 'Agrega tus productos con su método de venta y precio.',
        actionLabel: 'Agregar mi primer producto',
        actionIcon: Icons.add_rounded,
        onAction: () => _openForm(),
      );
    }

    return RefreshIndicator(
      color: AppColors.petrolAccent,
      onRefresh: _onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sectionGap,
          AppSpacing.screenHorizontal,
          88,
        ),
        itemCount: state.products.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSpacing.cardListGap),
        itemBuilder: (context, index) {
          final product = state.products[index];
          return _ProductCard(
            product: product,
            enabled: !state.isBusy,
            onEdit: () => _openForm(product: product),
            onDelete: () => _confirmDelete(product),
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ProductCard({
    required this.product,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });

  String _formatQuantity(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String _formatCurrency(double amount) {
    final isNegative = amount < 0;
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final sign = isNegative ? '-' : '';
    return '$sign\$$integerPart.${parts[1]}';
  }

  String get _saleMethodLabel {
    if (product.saleMethod == SaleMethod.Peso && product.weightKg != null) {
      return 'Peso · ${_formatQuantity(product.weightKg!)} kg';
    }
    return product.saleMethod.name;
  }

  @override
  Widget build(BuildContext context) {
    final description = product.description?.trim();
    final hasDescription = description != null && description.isNotEmpty;

    return Card(
      child: InkWell(
        onTap: enabled ? onEdit : null,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.navyPrimary,
                            borderRadius: BorderRadius.all(Radius.circular(7)),
                          ),
                          child: Text(
                            '#${product.identificationNumber}',
                            style: const TextStyle(
                              color: AppColors.surfaceWhite,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.petrolLight,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(7),
                            ),
                            border: Border.all(
                              color: AppColors.petrolBorder,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            _saleMethodLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navyPrimary,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ),
                        Text(
                          _formatCurrency(product.suggestedPrice),
                          style: AppTextStyles.amountMedium.copyWith(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (hasDescription) ...[
                      const SizedBox(height: 6),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar producto',
                onPressed: enabled ? onEdit : null,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.petrolAccent,
                ),
              ),
              IconButton(
                tooltip: 'Eliminar producto',
                onPressed: enabled ? onDelete : null,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.dangerRed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
