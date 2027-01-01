import 'dart:async';

import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_event.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_state.dart';
import 'package:apprem_v1/Presentation/routers/app_router.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:apprem_v1/Presentation/widgets/remission_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// Historial completo de remisiones con búsqueda por BLoC y scroll infinito.
class RemissionsHistoryPage extends StatefulWidget {
  const RemissionsHistoryPage({super.key});

  @override
  State<RemissionsHistoryPage> createState() => _RemissionsHistoryPageState();
}

class _RemissionsHistoryPageState extends State<RemissionsHistoryPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Carga siguiente página al llegar al 85% del scroll.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    if (maxScroll > 0 && currentScroll >= maxScroll * 0.85) {
      context.read<HistorialBloc>().add(const LoadMoreHistoryEvent());
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      context.read<HistorialBloc>().add(SearchHisotryEvent(value.trim()));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<HistorialBloc>().add(const SearchHisotryEvent(''));
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<HistorialBloc>();
    final pending = bloc.stream
        .firstWhere(
          (s) =>
              s.status == HistoryStatus.loaded ||
              s.status == HistoryStatus.error,
        )
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
    bloc.add(const LoadHistoryEvent(isRefresh: true));
    await pending;
  }

  void _openPreview(Remission item) {
    FocusScope.of(context).unfocus();
    context.push(
      AppRoutes.pdfPreview,
      extra: PdfPreviewArgs(remission: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasInputText = _searchController.text.trim().isNotEmpty;

    return BlocConsumer<HistorialBloc, HistorialState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage && curr.errorMessage != null,
      listener: (context, state) {
        AppFeedback.showError(
          context,
          state.errorMessage!,
          actionLabel: 'Reintentar',
          onAction: () =>
              context.read<HistorialBloc>().add(const LoadHistoryEvent()),
        );
      },
      builder: (context, state) {
        final isInitialLoading =
            state.isLoadingInitial || state.status == HistoryStatus.initial;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Remisiones'),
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
                    hintText: 'Buscar por cliente o folio (#0001)...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: hasInputText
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
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody({
    required HistorialState state,
    required bool isInitialLoading,
  }) {
    if (isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeQuery = state.searchQuery.trim().isNotEmpty
        ? state.searchQuery.trim()
        : _searchController.text.trim();

    if (state.remissions.isEmpty) {
      if (activeQuery.isNotEmpty) {
        return EmptyStateView(
          icon: Icons.search_off_rounded,
          title: "No se encontraron remisiones para '$activeQuery'",
          subtitle:
              'Prueba buscando por otro nombre de cliente o número de folio.',
          actionLabel: 'Limpiar búsqueda',
          actionIcon: Icons.clear_rounded,
          onAction: _clearSearch,
        );
      }

      if (state.status == HistoryStatus.error) {
        return EmptyStateView(
          icon: Icons.cloud_off_rounded,
          title: 'No se pudieron cargar las remisiones',
          subtitle: 'Intenta cargar nuevamente el historial.',
          actionLabel: 'Reintentar',
          actionIcon: Icons.refresh_rounded,
          onAction: () =>
              context.read<HistorialBloc>().add(const LoadHistoryEvent()),
        );
      }

      return EmptyStateView(
        icon: Icons.receipt_long_outlined,
        title: 'Aún no tienes remisiones registradas',
        subtitle: 'Las notas que guardes aparecerán ordenadas aquí.',
        actionLabel: 'Nueva Remisión',
        actionIcon: Icons.add_rounded,
        onAction: () => context.go(AppRoutes.createRemission),
      );
    }

    final items = state.remissions;
    final itemCount = items.length + (state.isLoadingMore ? 1 : 0);

    return RefreshIndicator(
      color: AppColors.petrolAccent,
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.sectionGap,
          AppSpacing.screenHorizontal,
          24,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index >= items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            );
          }

          final item = items[index];
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == items.length - 1 && !state.isLoadingMore
                  ? 0
                  : AppSpacing.cardListGap,
            ),
            child: RemissionCard(
              remission: item,
              onTap: () => _openPreview(item),
            ),
          );
        },
      ),
    );
  }
}
