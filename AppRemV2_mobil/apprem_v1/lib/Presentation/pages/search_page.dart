import 'dart:async';

import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_event.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_state.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_event.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_state.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_event.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_state.dart';
import 'package:apprem_v1/Presentation/routers/app_router.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/client_form_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:apprem_v1/Presentation/widgets/product_form_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/remission_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// Buscador global simultáneo y directorio de accesos a catálogos e historial.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  bool _isWaitingDebounce = false;
  GoRouterDelegate? _routerDelegate;
  bool _wasOnSearchRoot = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final delegate = GoRouter.of(context).routerDelegate;
    if (_routerDelegate != delegate) {
      _routerDelegate?.removeListener(_handleRouteChange);
      _routerDelegate = delegate;
      _routerDelegate!.addListener(_handleRouteChange);
    }
  }

  @override
  void dispose() {
    _routerDelegate?.removeListener(_handleRouteChange);
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // Sincroniza conteos y listas al regresar a la raíz de Buscar.
  void _handleRouteChange() {
    if (!mounted || _routerDelegate == null) return;
    final currentPath = _routerDelegate!.currentConfiguration.uri.path;
    final isOnSearchRoot = currentPath == AppRoutes.search;
    if (isOnSearchRoot && !_wasOnSearchRoot) {
      _reloadAll();
    }
    _wasOnSearchRoot = isOnSearchRoot;
  }

  void _reloadAll() {
    final q = _searchController.text.trim();
    context.read<ClientBloc>().add(LoadClientsEvent(query: q));
    context.read<ProductBloc>().add(LoadProductsEvent(query: q));
    context.read<HistorialBloc>().add(
          q.isEmpty
              ? const LoadHistoryEvent(isRefresh: true)
              : SearchHisotryEvent(q),
        );
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    _debounce?.cancel();

    if (trimmed.isEmpty) {
      setState(() => _isWaitingDebounce = false);
      _dispatchGlobalSearch('');
      return;
    }

    setState(() => _isWaitingDebounce = true);
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _isWaitingDebounce = false);
      _dispatchGlobalSearch(trimmed);
    });
  }

  void _dispatchGlobalSearch(String query) {
    context.read<ClientBloc>().add(SearchClientEvent(query));
    context.read<ProductBloc>().add(SearchProductsEvent(query));
    context.read<HistorialBloc>().add(SearchHisotryEvent(query));
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _isWaitingDebounce = false);
    _dispatchGlobalSearch('');
  }

  Future<void> _openClientEditor(Client client) async {
    FocusScope.of(context).unfocus();
    await ClientFormSheet.show(
      context,
      initialClient: client,
      clientBloc: context.read<ClientBloc>(),
    );
  }

  Future<void> _openProductEditor(Product product) async {
    FocusScope.of(context).unfocus();
    await ProductFormSheet.show(
      context,
      initialProduct: product,
      productBloc: context.read<ProductBloc>(),
    );
  }

  void _openRemissionPreview(Remission remission) {
    FocusScope.of(context).unfocus();
    context.push(
      AppRoutes.pdfPreview,
      extra: PdfPreviewArgs(remission: remission),
    );
  }

  @override
  Widget build(BuildContext context) {
    final typedText = _searchController.text.trim();
    final hasInput = typedText.isNotEmpty;

    return MultiBlocListener(
      listeners: [
        BlocListener<ClientBloc, ClientState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) =>
              AppFeedback.showError(context, state.errorMessage!),
        ),
        BlocListener<ProductBloc, ProductState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) =>
              AppFeedback.showError(context, state.errorMessage!),
        ),
        BlocListener<HistorialBloc, HistorialState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) =>
              AppFeedback.showError(context, state.errorMessage!),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buscar'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        body: Column(
          children: [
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
                  hintText: 'Buscar cliente, producto o folio...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: hasInput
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
              child: hasInput
                  ? _buildSearchResults(typedText)
                  : _buildDirectory(),
            ),
          ],
        ),
      ),
    );
  }

  // Estado A: Directorio con las 3 tarjetas de acceso.
  Widget _buildDirectory() {
    final clientState = context.watch<ClientBloc>().state;
    final productState = context.watch<ProductBloc>().state;
    final historialState = context.watch<HistorialBloc>().state;

    final clientsCount = clientState.clients.length;
    final productsCount = productState.products.length;
    final remissionsCount = historialState.remissions.length;
    final remissionsCountLabel =
        (!historialState.hasReachedMax && remissionsCount > 0)
            ? '$remissionsCount+ registros'
            : (remissionsCount == 1
                ? '1 registro'
                : '$remissionsCount registros');

    return RefreshIndicator(
      color: AppColors.petrolAccent,
      onRefresh: () async => _reloadAll(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sectionGapLarge,
          AppSpacing.screenHorizontal,
          24,
        ),
        children: [
          const Text(
            'Explorar catálogos e historial',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
          const SizedBox(height: 14),
          _DirectoryAccessCard(
            icon: Icons.people_outline_rounded,
            title: 'Clientes',
            countLabel:
                clientState.status == ClientStatus.loading && clientsCount == 0
                    ? 'Cargando...'
                    : (clientsCount == 1
                        ? '1 registro'
                        : '$clientsCount registros'),
            onTap: () => context.go(AppRoutes.clients),
          ),
          const SizedBox(height: 12),
          _DirectoryAccessCard(
            icon: Icons.inventory_2_outlined,
            title: 'Productos',
            countLabel: productState.status == ProductStatus.loading &&
                    productsCount == 0
                ? 'Cargando...'
                : (productsCount == 1
                    ? '1 registro'
                    : '$productsCount registros'),
            onTap: () => context.go(AppRoutes.products),
          ),
          const SizedBox(height: 12),
          _DirectoryAccessCard(
            icon: Icons.receipt_long_outlined,
            title: 'Remisiones',
            countLabel: historialState.isLoadingInitial
                ? 'Cargando...'
                : remissionsCountLabel,
            onTap: () => context.go(AppRoutes.remissionsHistory),
          ),
        ],
      ),
    );
  }

  // Estado B: Resultados globales agrupados de los 3 BLoCs.
  Widget _buildSearchResults(String typedQuery) {
    if (_isWaitingDebounce) {
      return const Center(child: CircularProgressIndicator());
    }

    final clientState = context.watch<ClientBloc>().state;
    final productState = context.watch<ProductBloc>().state;
    final historialState = context.watch<HistorialBloc>().state;

    final clients = clientState.clients;
    final products = productState.products;
    final remissions = historialState.remissions;

    final isLoadingAny = clientState.status == ClientStatus.loading ||
        productState.status == ProductStatus.loading ||
        historialState.status == HistoryStatus.loading;

    if (clients.isEmpty && products.isEmpty && remissions.isEmpty) {
      if (isLoadingAny) {
        return const Center(child: CircularProgressIndicator());
      }
      return EmptyStateView(
        icon: Icons.search_off_rounded,
        title: "No encontramos coincidencias para '$typedQuery'",
        subtitle: 'Intenta buscar por otro nombre, producto o número de folio.',
        actionLabel: 'Limpiar búsqueda',
        actionIcon: Icons.clear_rounded,
        onAction: _clearSearch,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.sectionGap,
        AppSpacing.screenHorizontal,
        24,
      ),
      children: [
        if (clients.isNotEmpty) ...[
          _GroupHeader(title: 'Clientes encontrados', count: clients.length),
          const SizedBox(height: 10),
          for (var i = 0; i < clients.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.cardListGap),
            _ClientResultCard(
              client: clients[i],
              onTap: () => _openClientEditor(clients[i]),
            ),
          ],
          if (remissions.isNotEmpty || products.isNotEmpty)
            const SizedBox(height: AppSpacing.sectionGapLarge),
        ],
        if (remissions.isNotEmpty) ...[
          _GroupHeader(
            title: 'Remisiones encontradas',
            count: remissions.length,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < remissions.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.cardListGap),
            RemissionCard(
              remission: remissions[i],
              onTap: () => _openRemissionPreview(remissions[i]),
            ),
          ],
          if (products.isNotEmpty)
            const SizedBox(height: AppSpacing.sectionGapLarge),
        ],
        if (products.isNotEmpty) ...[
          _GroupHeader(title: 'Productos encontrados', count: products.length),
          const SizedBox(height: 10),
          for (var i = 0; i < products.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.cardListGap),
            _ProductResultCard(
              product: products[i],
              onTap: () => _openProductEditor(products[i]),
            ),
          ],
        ],
      ],
    );
  }
}

class _DirectoryAccessCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String countLabel;
  final VoidCallback onTap;

  const _DirectoryAccessCard({
    required this.icon,
    required this.title,
    required this.countLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.petrolLight,
                  borderRadius: const BorderRadius.all(Radius.circular(14)),
                  border: Border.all(color: AppColors.petrolBorder),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 26, color: AppColors.petrolAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      countLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 24,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String title;
  final int count;

  const _GroupHeader({
    required this.title,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.petrolLight,
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            border: Border.all(color: AppColors.petrolBorder),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClientResultCard extends StatelessWidget {
  final Client client;
  final VoidCallback onTap;

  const _ClientResultCard({
    required this.client,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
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
                            '#${client.identificationNumber}',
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
                            client.clientName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            client.locationClient,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.edit_outlined,
                size: 19,
                color: AppColors.petrolAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductResultCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _ProductResultCard({
    required this.product,
    required this.onTap,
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
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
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
                              Radius.circular(6),
                            ),
                            border: Border.all(color: AppColors.petrolBorder),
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
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.edit_outlined,
                size: 19,
                color: AppColors.petrolAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
