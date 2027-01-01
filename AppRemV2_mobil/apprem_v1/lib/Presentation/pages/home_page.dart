import 'dart:async';

import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_event.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_state.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_state.dart';
import 'package:apprem_v1/Presentation/routers/app_router.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/app_image_viewer.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:apprem_v1/Presentation/widgets/remission_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Pantalla 1 — Inicio: resumen del negocio, acción principal y últimas remisiones.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const int _maxRecentItems = 10;

  Future<void> _onRefresh(BuildContext context) async {
    final bloc = context.read<HistorialBloc>();
    final pending = bloc.stream
        .firstWhere((s) =>
            s.status == HistoryStatus.loaded || s.status == HistoryStatus.error)
        .timeout(const Duration(seconds: 10), onTimeout: () => bloc.state);
    bloc.add(const LoadHistoryEvent(isRefresh: true));
    await pending;
  }

  void _retryLoad(BuildContext context) {
    context.read<HistorialBloc>().add(const LoadHistoryEvent());
  }

  void _openRemission(BuildContext context, Remission item) {
    context.push(AppRoutes.pdfPreview, extra: PdfPreviewArgs(remission: item));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HistorialBloc, HistorialState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage && curr.errorMessage != null,
      listener: (context, state) {
        AppFeedback.showError(
          context,
          state.errorMessage!,
          actionLabel: 'Reintentar',
          onAction: () => _retryLoad(context),
        );
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppColors.petrolAccent,
            onRefresh: () => _onRefresh(context),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const _BusinessHeader(),
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: const _PrimaryActionCard(),
                ),
                const _RecentHeader(),
                const SizedBox(height: AppSpacing.cardListGap),
                BlocBuilder<HistorialBloc, HistorialState>(
                  builder: (context, state) => _buildRecentList(context, state),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentList(BuildContext context, HistorialState state) {
    if (state.isLoadingInitial || state.status == HistoryStatus.initial) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.remissions.isEmpty) {
      if (state.status == HistoryStatus.error) {
        return EmptyStateView(
          compact: true,
          icon: Icons.cloud_off_rounded,
          title: 'No se pudo cargar el historial',
          subtitle: 'Revisa e intenta nuevamente.',
          actionLabel: 'Reintentar',
          actionIcon: Icons.refresh_rounded,
          onAction: () => _retryLoad(context),
        );
      }
      return EmptyStateView(
        compact: true,
        icon: Icons.receipt_long_outlined,
        title: 'Aún no has creado notas de remisión',
        subtitle: 'Crea tu primera nota y aparecerá aquí.',
        actionLabel: 'Crear remisión',
        actionIcon: Icons.add_rounded,
        onAction: () => context.go(AppRoutes.createRemission),
      );
    }

    final recent = state.remissions.take(_maxRecentItems).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
      ),
      child: Column(
        children: [
          for (var i = 0; i < recent.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.cardListGap),
            RemissionCard(
              remission: recent[i],
              onTap: () => _openRemission(context, recent[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _BusinessHeader extends StatelessWidget {
  const _BusinessHeader();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionBloc, SessionState>(
      buildWhen: (prev, curr) =>
          prev.account != curr.account || prev.user != curr.user,
      builder: (context, state) {
        final companyName = state.account?.companyName?.trim();
        final displayCompany = (companyName == null || companyName.isEmpty)
            ? 'Mi Negocio'
            : companyName;

        final sellerName = state.user?.userName?.trim();
        final hasSeller = sellerName != null && sellerName.isNotEmpty;
        final isBackupActive = state.hasActiveSubscription;

        return Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            12,
            AppSpacing.screenHorizontal,
            0,
          ),
          padding: const EdgeInsets.fromLTRB(18, 20, 8, 52),
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.navyPrimary,
                AppColors.navyPrimary,
                AppColors.petrolAccent,
              ],
              stops: [0.0, 0.6, 1.0],
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: const BorderRadius.all(Radius.circular(16)),
                  border: Border.all(
                    color: AppColors.surfaceWhite.withValues(alpha: 0.6),
                  ),
                ),
                child: AppImageViewer(
                  path: state.account?.companyLogoUrl,
                  width: 68,
                  height: 68,
                  fit: BoxFit.cover,
                  borderRadius: const BorderRadius.all(Radius.circular(15)),
                  placeholder: _InitialsAvatar(name: displayCompany),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayCompany,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.surfaceWhite,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasSeller ? sellerName : 'Configura tu nombre',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        fontStyle:
                            hasSeller ? FontStyle.normal : FontStyle.italic,
                        color: AppColors.surfaceWhite.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StatusChip(isBackupActive: isBackupActive),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Editar perfil',
                onPressed: () => context.go(AppRoutes.profile),
                icon: const Icon(
                  Icons.edit_outlined,
                  color: AppColors.surfaceWhite,
                  size: 26,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  final bool isBackupActive;

  const _StatusChip({required this.isBackupActive});

  @override
  Widget build(BuildContext context) {
    final label = isBackupActive ? 'Respaldo Activo' : 'Modo Local';
    final icon =
        isBackupActive ? Icons.cloud_done_outlined : Icons.smartphone_rounded;
    final bg = isBackupActive
        ? AppColors.successBg
        : AppColors.surfaceWhite.withValues(alpha: 0.16);
    final fg = isBackupActive ? AppColors.successGreen : AppColors.surfaceWhite;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.all(Radius.circular(20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String name;

  const _InitialsAvatar({required this.name});

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'MN';
    if (parts.length == 1) {
      final w = parts.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.petrolLight,
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.navyPrimary,
        ),
      ),
    );
  }
}

class _PrimaryActionCard extends StatelessWidget {
  const _PrimaryActionCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal + 12,
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.petrolAccent,
              foregroundColor: AppColors.surfaceWhite,
              minimumSize: const Size.fromHeight(AppSpacing.ctaButtonHeight),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => context.go(AppRoutes.createRemission),
            icon: const Icon(Icons.add_rounded, size: 24),
            label: const Text('Nueva Remisión'),
          ),
        ),
      ),
    );
  }
}

class _RecentHeader extends StatelessWidget {
  const _RecentHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.screenHorizontal,
        right: 4,
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Recientes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.navyPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => context.go(AppRoutes.remissionsHistory),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Ver todas'),
                SizedBox(width: 2),
                Icon(Icons.chevron_right_rounded, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
