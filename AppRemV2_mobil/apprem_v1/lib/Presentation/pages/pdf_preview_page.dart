import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_state.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_event.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_state.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/routers/app_router.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

// Pantalla completa de previsualización y compartición del comprobante PDF.
class PdfPreviewPage extends StatefulWidget {
  final PdfPreviewArgs? args;

  const PdfPreviewPage({
    super.key,
    required this.args,
  });

  @override
  State<PdfPreviewPage> createState() => _PdfPreviewPageState();
}

class _PdfPreviewPageState extends State<PdfPreviewPage> {
  PdfGenerateBloc? _pdfBloc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pdfBloc = context.read<PdfGenerateBloc>();
  }

  @override
  void dispose() {
    final bloc = _pdfBloc;
    if (bloc != null && !bloc.isClosed) {
      bloc.add(const ResetPdfStateEvent());
    }
    super.dispose();
  }

  void _closePage() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  String _formatFolioTitle(Remission? remission) {
    if (remission == null) return 'Vista Previa PDF';
    final clean = remission.folio.trim();
    if (clean.isEmpty) return 'Nota de Remisión';
    final normalized = clean.startsWith('#') ? clean : '#$clean';
    return 'Nota $normalized';
  }

  void _triggerGenerate(Remission remission) {
    final sellerName = context.read<SessionBloc>().state.user?.userName;
    context.read<PdfGenerateBloc>().add(
          GeneratePdfPreviewEvent(
            remission: remission,
            clientLocation: widget.args?.clientLocation,
            sellerName: sellerName,
          ),
        );
  }

  void _handleShare(Remission remission, PdfGenerateState pdfState) {
    // Regla 6: asegurar que los bytes ya estén en memoria antes de compartir.
    if (pdfState.isBusy || !pdfState.hasPdfReady) return;

    final sellerName = context.read<SessionBloc>().state.user?.userName;
    context.read<PdfGenerateBloc>().add(
          SharePdfEvent(
            remission: remission,
            clientLocation: widget.args?.clientLocation,
            sellerName: sellerName,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final historialState = context.watch<HistorialBloc>().state;
    final pdfState = context.watch<PdfGenerateBloc>().state;

    final effectiveRemission =
        widget.args?.remission ?? historialState.selectedRemission;

    final canShare = effectiveRemission != null &&
        !pdfState.isBusy &&
        pdfState.hasPdfReady &&
        pdfState.status != PdfGenerateStatus.error;

    return MultiBlocListener(
      listeners: [
        BlocListener<HistorialBloc, HistorialState>(
          listenWhen: (prev, curr) =>
              prev.selectedRemission != curr.selectedRemission ||
              (prev.errorMessage != curr.errorMessage &&
                  curr.errorMessage != null),
          listener: (context, state) {
            if (widget.args?.remission == null &&
                state.selectedRemission != null) {
              _triggerGenerate(state.selectedRemission!);
              return;
            }
            if (state.errorMessage != null) {
              AppFeedback.showError(context, state.errorMessage!);
            }
          },
        ),
        BlocListener<PdfGenerateBloc, PdfGenerateState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) {
            AppFeedback.showError(context, state.errorMessage!);
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.navyPrimary,
          foregroundColor: AppColors.surfaceWhite,
          leading: IconButton(
            tooltip: 'Volver',
            onPressed: _closePage,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            _formatFolioTitle(effectiveRemission),
            style: const TextStyle(
              color: AppColors.surfaceWhite,
              fontSize: 19,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
        ),
        body: _buildBody(
          remission: effectiveRemission,
          historialState: historialState,
          pdfState: pdfState,
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(
            color: AppColors.surfaceWhite,
            border: Border(
              top: BorderSide(color: AppColors.borderNeutral, width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            12,
            AppSpacing.screenHorizontal,
            12,
          ),
          child: SafeArea(
            top: false,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.petrolAccent,
                foregroundColor: AppColors.surfaceWhite,
                minimumSize: const Size.fromHeight(AppSpacing.ctaButtonHeight),
              ),
              onPressed: canShare
                  ? () => _handleShare(effectiveRemission, pdfState)
                  : null,
              icon: pdfState.status == PdfGenerateStatus.sharing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.surfaceWhite,
                      ),
                    )
                  : const Icon(Icons.share_rounded, size: 20),
              label: const Text('Compartir PDF (WhatsApp / Otros)'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required Remission? remission,
    required HistorialState historialState,
    required PdfGenerateState pdfState,
  }) {
    final args = widget.args;
    final hasValidId =
        args?.remissionId != null && args!.remissionId!.trim().isNotEmpty;

    if (args == null || (args.remission == null && !hasValidId)) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'No se encontró la nota de remisión',
        subtitle: 'No se recibieron datos válidos para generar el PDF.',
        actionLabel: 'Volver',
        actionIcon: Icons.arrow_back_rounded,
        onAction: _closePage,
      );
    }

    // Carga desde HistorialBloc cuando solo se recibió remissionId.
    if (remission == null) {
      if (historialState.status == HistoryStatus.initial ||
          historialState.status == HistoryStatus.loadingDetail) {
        return const _PdfLoadingView(
          message: 'Cargando información de la nota...',
        );
      }

      return EmptyStateView(
        icon: Icons.receipt_long_outlined,
        title: 'No se pudo cargar la remisión',
        subtitle: historialState.errorMessage ??
            'La nota solicitada no está disponible.',
        actionLabel: 'Volver',
        actionIcon: Icons.arrow_back_rounded,
        onAction: _closePage,
      );
    }

    if (pdfState.status == PdfGenerateStatus.error) {
      return EmptyStateView(
        icon: Icons.picture_as_pdf_outlined,
        title: 'Ocurrió un problema con el PDF',
        subtitle:
            pdfState.errorMessage ?? 'No fue posible procesar el comprobante.',
        actionLabel: 'Reintentar',
        actionIcon: Icons.refresh_rounded,
        onAction: () => _triggerGenerate(remission),
      );
    }

    if (pdfState.status == PdfGenerateStatus.generating ||
        !pdfState.hasPdfReady) {
      return const _PdfLoadingView(
        message: 'Generando comprobante PDF...',
      );
    }

    final cachedBytes = pdfState.pdfBytes!;

    return PdfPreview(
      build: (_) async => cachedBytes,
      canChangePageFormat: false,
      canChangeOrientation: false,
      canDebug: false,
      allowSharing: false,
      allowPrinting: false,
      maxPageWidth: 680,
      pdfFileName: 'Remision_${remission.folio.trim()}.pdf',
      scrollViewDecoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
      ),
      loadingWidget: const _PdfLoadingView(
        message: 'Generando comprobante PDF...',
      ),
    );
  }
}

class _PdfLoadingView extends StatelessWidget {
  final String message;

  const _PdfLoadingView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.petrolAccent),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
