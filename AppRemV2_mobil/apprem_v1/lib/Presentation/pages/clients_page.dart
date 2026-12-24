import 'dart:async';

import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_event.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_state.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/client_form_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Catálogo de clientes con búsqueda local, alta, edición y Soft Delete.
class ClientsPage extends StatefulWidget {
  const ClientsPage({super.key});

  @override
  State<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends State<ClientsPage> {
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
      context.read<ClientBloc>().add(SearchClientEvent(value.trim()));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<ClientBloc>().add(const SearchClientEvent(''));
  }

  Future<void> _onRefresh() async {
    final bloc = context.read<ClientBloc>();
    final pending = bloc.stream
        .firstWhere(
          (s) =>
              s.status == ClientStatus.loaded || s.status == ClientStatus.error,
        )
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
    bloc.add(LoadClientsEvent(query: _searchController.text.trim()));
    await pending;
  }

  Future<void> _openForm({Client? client}) async {
    FocusScope.of(context).unfocus();
    await ClientFormSheet.show(
      context,
      initialClient: client,
      clientBloc: context.read<ClientBloc>(),
    );
  }

  Future<void> _confirmDelete(Client client) async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '¿Eliminar a ${client.clientName}?',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'Este cliente dejará de aparecer en nuevas remisiones, pero tus notas anteriores quedarán intactas.',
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
    context.read<ClientBloc>().add(DeleteClientEvent(client));
  }

  @override
  Widget build(BuildContext context) {
    final hasSearchText = _searchController.text.trim().isNotEmpty;

    return BlocConsumer<ClientBloc, ClientState>(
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
            (state.status == ClientStatus.initial ||
                state.status == ClientStatus.loading) &&
            state.clients.isEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Clientes'),
            bottom: state.isBusy && state.clients.isNotEmpty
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
            tooltip: 'Nuevo cliente',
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
                    hintText: 'Buscar por nombre, dirección o #...',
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
    required ClientState state,
    required bool isInitialLoading,
    required bool hasQuery,
  }) {
    if (isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.clients.isEmpty) {
      if (hasQuery) {
        return EmptyStateView(
          icon: Icons.search_off_rounded,
          title: 'Sin clientes que coincidan con tu búsqueda',
          subtitle: 'Intenta con otro nombre, dirección o número.',
          actionLabel: 'Limpiar búsqueda',
          actionIcon: Icons.clear_rounded,
          onAction: _clearSearch,
        );
      }

      return EmptyStateView(
        icon: Icons.people_outline_rounded,
        title: 'Aún no tienes clientes registrados',
        subtitle: 'Agrega tus clientes frecuentes para seleccionarlos rápido.',
        actionLabel: 'Agregar mi primer cliente',
        actionIcon: Icons.person_add_alt_1_rounded,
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
        itemCount: state.clients.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSpacing.cardListGap),
        itemBuilder: (context, index) {
          final client = state.clients[index];
          return _ClientCard(
            client: client,
            enabled: !state.isBusy,
            onEdit: () => _openForm(client: client),
            onDelete: () => _confirmDelete(client),
          );
        },
      ),
    );
  }
}

class _ClientCard extends StatelessWidget {
  final Client client;
  final bool enabled;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ClientCard({
    required this.client,
    required this.enabled,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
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
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1.5),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            client.locationClient,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar cliente',
                onPressed: enabled ? onEdit : null,
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 20,
                  color: AppColors.petrolAccent,
                ),
              ),
              IconButton(
                tooltip: 'Eliminar cliente',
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
