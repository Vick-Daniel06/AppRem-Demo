import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_event.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_state.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_event.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_state.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_state.dart';
import 'package:apprem_v1/Presentation/routers/app_router.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/app_image_viewer.dart';
import 'package:apprem_v1/Presentation/widgets/client_form_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/empty_state_view.dart';
import 'package:apprem_v1/Presentation/widgets/line_item_editor_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/product_form_sheet.dart';
import 'package:apprem_v1/Presentation/widgets/signature_pad_modal.dart';
import 'package:apprem_v1/injection_container.dart' as di;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

// Formulario completo para crear una nueva nota de remisión.
class CreateRemissionPage extends StatefulWidget {
  const CreateRemissionPage({super.key});

  @override
  State<CreateRemissionPage> createState() => _CreateRemissionPageState();
}

class _CreateRemissionPageState extends State<CreateRemissionPage> {
  GoRouterDelegate? _routerDelegate;
  bool _wasOnCreateTab = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final delegate = GoRouter.of(context).routerDelegate;
    if (_routerDelegate != delegate) {
      _routerDelegate?.removeListener(_handleRouteChange);
      _routerDelegate = delegate;
      _wasOnCreateTab =
          delegate.currentConfiguration.uri.path == AppRoutes.createRemission;
      _routerDelegate!.addListener(_handleRouteChange);
    }
  }

  @override
  void dispose() {
    _routerDelegate?.removeListener(_handleRouteChange);
    super.dispose();
  }

  // Refresca catálogos al volver a esta pestaña por si hubo cambios en Clientes/Productos.
  void _handleRouteChange() {
    if (!mounted || _routerDelegate == null) return;
    final isOnCreate =
        _routerDelegate!.currentConfiguration.uri.path ==
        AppRoutes.createRemission;
    if (isOnCreate && !_wasOnCreateTab) {
      context.read<RemformBloc>().add(const RefreshFormCatalogsEvent());
    }
    _wasOnCreateTab = isOnCreate;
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

  bool _hasDraftData(RemformState remState, DeviceActionState deviceState) {
    return remState.selectedClient != null ||
        remState.lines.isNotEmpty ||
        deviceState.hasEvidencePhoto ||
        deviceState.hasClientSignature ||
        deviceState.hasSellerSignature;
  }

  String? _resolveSellerSignature(
    SessionState sessionState,
    DeviceActionState deviceState,
  ) {
    final tempSig = deviceState.sellerSignaturePath?.trim();
    if (tempSig != null && tempSig.isNotEmpty) return tempSig;

    final profileSig = sessionState.user?.userSignatureUrl?.trim();
    if (profileSig != null && profileSig.isNotEmpty) return profileSig;

    return null;
  }

  Future<void> _handleClearDraft(
    RemformState remState,
    DeviceActionState deviceState,
  ) async {
    if (!_hasDraftData(remState, deviceState)) {
      AppFeedback.showError(context, 'El formulario ya está limpio.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          '¿Limpiar borrador?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'Se descartarán el cliente seleccionado, los productos, la foto de evidencia y las firmas capturadas en esta nota.',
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
            child: const Text('Limpiar'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    context.read<DeviceActionBloc>().add(const DiscardDraftMediaEvent());
    context.read<RemformBloc>().add(const ResetRemissionFormEvent());
    AppFeedback.showSuccess(context, 'Borrador limpiado.');
  }

  Future<void> _openClientSelector() async {
    final remformBloc = context.read<RemformBloc>();
    remformBloc.add(const RefreshFormCatalogsEvent());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) => BlocProvider<RemformBloc>.value(
        value: remformBloc,
        child: const _ClientSelectorSheet(),
      ),
    );
  }

  Future<void> _openProductSelector() async {
    final remformBloc = context.read<RemformBloc>();
    remformBloc.add(const RefreshFormCatalogsEvent());

    final chosenProduct = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) => BlocProvider<RemformBloc>.value(
        value: remformBloc,
        child: const _ProductSelectorSheet(),
      ),
    );

    if (!mounted || chosenProduct == null) return;

    await LineItemEditorSheet.show(
      context,
      product: chosenProduct,
      remformBloc: remformBloc,
    );
  }

  Future<void> _openLineEditor(RemissionLineDraft draft) async {
    await LineItemEditorSheet.show(
      context,
      product: draft.product,
      existingDraft: draft,
      remformBloc: context.read<RemformBloc>(),
    );
  }

  Future<void> _showEvidenceSourceSheet() async {
    final source = await showModalBottomSheet<ImageCaptureSource>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            16,
            AppSpacing.screenHorizontal,
            16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cambiar foto de evidencia',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.petrolAccent,
                ),
                title: const Text(
                  'Tomar foto',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(ImageCaptureSource.camera),
              ),
              ListTile(
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.petrolAccent,
                ),
                title: const Text(
                  'Elegir de galería',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () =>
                    Navigator.of(sheetContext).pop(ImageCaptureSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || source == null) return;
    context.read<DeviceActionBloc>().add(CaptureEvidencePhotoEvent(source));
  }

  Future<void> _captureSignature(SignatureOwner owner) async {
    final pngBytes = await SignaturePadModal.show(
      context,
      owner: owner,
    );
    if (!mounted || pngBytes == null) return;
    context.read<DeviceActionBloc>().add(
          SaveRemissionSignatureEvent(
            pngBytes: pngBytes,
            owner: owner,
          ),
        );
  }

  void _handleSaveRemission({
    required SessionState sessionState,
    required RemformState remformState,
    required DeviceActionState deviceState,
  }) {
    if (remformState.isSubmitting || deviceState.isBusy) return;

    // Validación en orden estricto (Sección 4 — Pantalla 3).
    if (remformState.selectedClient == null) {
      AppFeedback.showError(
        context,
        'Selecciona un cliente antes de guardar la remisión.',
      );
      return;
    }

    if (remformState.lines.isEmpty) {
      AppFeedback.showError(
        context,
        'Agrega al menos un producto a la remisión.',
      );
      return;
    }

    if (!deviceState.hasClientSignature) {
      AppFeedback.showError(
        context,
        'Falta la firma de conformidad del cliente.',
      );
      return;
    }

    final sellerSig = _resolveSellerSignature(sessionState, deviceState);

    final account = sessionState.account;
    if (account == null) {
      AppFeedback.showError(
        context,
        'No se encontró una cuenta activa del negocio.',
      );
      return;
    }

    context.read<RemformBloc>().add(
          SubmitRemissionEvent(
            account: account,
            clientSignaturePath: deviceState.clientSignaturePath,
            userSignaturePath: sellerSig,
            fotoEvidenciaPath: deviceState.evidencePhotoPath,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = context.watch<SessionBloc>().state;
    final remformState = context.watch<RemformBloc>().state;
    final deviceState = context.watch<DeviceActionBloc>().state;

    final isBusy = remformState.isSubmitting || deviceState.isBusy;
    final profileSellerSig = sessionState.user?.userSignatureUrl?.trim();
    final hasProfileSellerSig =
        profileSellerSig != null && profileSellerSig.isNotEmpty;
    final hasDraft = _hasDraftData(remformState, deviceState);

    final rawFolio = remformState.nextFolio.trim();
    final folioChipLabel = rawFolio.startsWith('#')
        ? 'Folio $rawFolio'
        : 'Folio #$rawFolio';

    return MultiBlocListener(
      listeners: [
        BlocListener<DeviceActionBloc, DeviceActionState>(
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
        ),
        BlocListener<RemformBloc, RemformState>(
          listenWhen: (prev, curr) =>
              prev.status != curr.status ||
              (prev.errorMessage != curr.errorMessage &&
                  curr.errorMessage != null),
          listener: (context, state) {
            if (state.status == RemissionFormStatus.submitted &&
                state.createdRemission != null) {
              final created = state.createdRemission!;
              final clientLocation = state.selectedClient?.locationClient;

              if (state.successMessage != null) {
                AppFeedback.showSuccess(context, state.successMessage!);
              }

              // Regla 7: limpiar estado sin borrar los archivos definitivos del disco.
              context
                  .read<DeviceActionBloc>()
                  .add(const ResetDeviceActionStateEvent());
              context
                  .read<RemformBloc>()
                  .add(const ResetRemissionFormEvent());

              context.push(
                AppRoutes.pdfPreview,
                extra: PdfPreviewArgs(
                  remission: created,
                  clientLocation: clientLocation,
                ),
              );
              return;
            }

            if (state.errorMessage != null) {
              AppFeedback.showError(context, state.errorMessage!);
            }
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Flexible(
                child: Text(
                  'Nueva Remisión',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.navyPrimary,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: Text(
                  folioChipLabel,
                  style: const TextStyle(
                    color: AppColors.surfaceWhite,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTextStyles.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Limpiar borrador',
              onPressed: isBusy
                  ? null
                  : () => _handleClearDraft(remformState, deviceState),
              icon: Icon(
                Icons.cleaning_services_outlined,
                color: hasDraft ? AppColors.dangerRed : AppColors.textSecondary,
                size: 21,
              ),
            ),
          ],
          bottom: isBusy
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
        body: remformState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenHorizontal,
                        AppSpacing.sectionGap,
                        AppSpacing.screenHorizontal,
                        24,
                      ),
                      children: [
                        // Sección 1: Cliente
                        const _FormSectionTitle(
                          number: '1',
                          title: 'Cliente',
                          badgeText: 'Obligatorio',
                        ),
                        const SizedBox(height: 8),
                        _ClientSectionCard(
                          selectedClient: remformState.selectedClient,
                          enabled: !isBusy,
                          onTap: _openClientSelector,
                        ),
                        const SizedBox(height: AppSpacing.sectionGapLarge),

                        // Sección 2: Productos / Partidas
                        _FormSectionTitle(
                          number: '2',
                          title: 'Productos',
                          badgeText: remformState.lines.isEmpty
                              ? 'Mín. 1'
                              : '${remformState.lines.length} ${remformState.lines.length == 1 ? 'partida' : 'partidas'}',
                        ),
                        const SizedBox(height: 8),
                        _ProductsSectionCard(
                          lines: remformState.lines,
                          enabled: !isBusy,
                          formatCurrency: _formatCurrency,
                          onAddProduct: _openProductSelector,
                          onEditLine: _openLineEditor,
                          onRemoveLine: (draftId) => context
                              .read<RemformBloc>()
                              .add(RemoveRemissionLineEvent(draftId)),
                        ),
                        const SizedBox(height: AppSpacing.sectionGapLarge),

                        // Sección 3: Evidencia Fotográfica
                        const _FormSectionTitle(
                          number: '3',
                          title: 'Evidencia fotográfica',
                          badgeText: 'Opcional',
                          isOptional: true,
                        ),
                        const SizedBox(height: 8),
                        _EvidenceSectionCard(
                          deviceState: deviceState,
                          enabled: !isBusy,
                          onCaptureCamera: () => context
                              .read<DeviceActionBloc>()
                              .add(
                                const CaptureEvidencePhotoEvent(
                                  ImageCaptureSource.camera,
                                ),
                              ),
                          onCaptureGallery: () => context
                              .read<DeviceActionBloc>()
                              .add(
                                const CaptureEvidencePhotoEvent(
                                  ImageCaptureSource.gallery,
                                ),
                              ),
                          onChangePhoto: _showEvidenceSourceSheet,
                          onRemovePhoto: () => context
                              .read<DeviceActionBloc>()
                              .add(const RemoveEvidencePhotoEvent()),
                        ),
                        const SizedBox(height: AppSpacing.sectionGapLarge),

                        // Sección 4: Firmas
                        _FormSectionTitle(
                          number: '4',
                          title: hasProfileSellerSig
                              ? 'Firma de conformidad'
                              : 'Firmas de conformidad',
                          badgeText: 'Cliente obligatoria',
                        ),
                        const SizedBox(height: 8),
                        if (!hasProfileSellerSig) ...[
                          _SellerSignatureCard(
                            signaturePath: deviceState.sellerSignaturePath,
                            hasSignature: deviceState.hasSellerSignature,
                            enabled: !isBusy,
                            onSignNow: () =>
                                _captureSignature(SignatureOwner.seller),
                            onRemove: () =>
                                context.read<DeviceActionBloc>().add(
                                      const RemoveRemissionSignatureEvent(
                                        SignatureOwner.seller,
                                      ),
                                    ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _ClientSignatureCard(
                          signaturePath: deviceState.clientSignaturePath,
                          hasSignature: deviceState.hasClientSignature,
                          enabled: !isBusy,
                          onSignOrRepeat: () =>
                              _captureSignature(SignatureOwner.client),
                        ),
                      ],
                    ),
                  ),

                  // Barra fija inferior con Total y botón Guardar Remisión
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceWhite,
                      border: Border(
                        top: BorderSide(
                          color: AppColors.borderNeutral,
                          width: 1,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      12,
                      AppSpacing.screenHorizontal,
                      12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatCurrency(remformState.totalAmount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.amountLarge.copyWith(
                                  color: AppColors.navyPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.successGreen,
                            foregroundColor: AppColors.surfaceWhite,
                            minimumSize: const Size(188, 52),
                          ),
                          onPressed: isBusy
                              ? null
                              : () => _handleSaveRemission(
                                    sessionState: sessionState,
                                    remformState: remformState,
                                    deviceState: deviceState,
                                  ),
                          icon: remformState.isSubmitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.surfaceWhite,
                                  ),
                                )
                              : const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 20,
                                ),
                          label: const Text('Guardar Remisión'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  final String number;
  final String title;
  final String badgeText;
  final bool isOptional;

  const _FormSectionTitle({
    required this.number,
    required this.title,
    required this.badgeText,
    this.isOptional = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.navyPrimary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              color: AppColors.surfaceWhite,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.navyPrimary,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isOptional ? AppColors.scaffoldBg : AppColors.petrolLight,
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            border: Border.all(
              color:
                  isOptional ? AppColors.borderNeutral : AppColors.petrolBorder,
            ),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color:
                  isOptional ? AppColors.textSecondary : AppColors.navyPrimary,
              fontFeatures: AppTextStyles.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClientSectionCard extends StatelessWidget {
  final Client? selectedClient;
  final bool enabled;
  final VoidCallback onTap;

  const _ClientSectionCard({
    required this.selectedClient,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final client = selectedClient;

    return Card(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppSpacing.cardRadius)),
        side: BorderSide(color: AppColors.petrolBorder, width: 1.4),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: client == null
              ? Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.petrolLight,
                        borderRadius: BorderRadius.all(Radius.circular(11)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_search_outlined,
                        color: AppColors.petrolAccent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seleccionar cliente',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.petrolAccent,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Elige un cliente del catálogo o registra uno nuevo',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.petrolAccent,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.petrolLight,
                        borderRadius: BorderRadius.all(Radius.circular(11)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppColors.petrolAccent,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.navyPrimary,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(6),
                                  ),
                                ),
                                child: Text(
                                  '#${client.identificationNumber}',
                                  style: const TextStyle(
                                    color: AppColors.surfaceWhite,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: AppTextStyles.tabularFigures,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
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
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 3),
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
                    TextButton(
                      onPressed: enabled ? onTap : null,
                      child: const Text('Cambiar'),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ProductsSectionCard extends StatelessWidget {
  final List<RemissionLineDraft> lines;
  final bool enabled;
  final String Function(double) formatCurrency;
  final VoidCallback onAddProduct;
  final ValueChanged<RemissionLineDraft> onEditLine;
  final ValueChanged<String> onRemoveLine;

  const _ProductsSectionCard({
    required this.lines,
    required this.enabled,
    required this.formatCurrency,
    required this.onAddProduct,
    required this.onEditLine,
    required this.onRemoveLine,
  });

  String _formatQty(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String _unitLabel(SaleMethod method) => switch (method) {
        SaleMethod.Unidad => 'uds',
        SaleMethod.Peso => 'kg',
        SaleMethod.Metro => 'm',
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (lines.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  'Aún no hay productos en esta nota.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else ...[
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const Divider(height: 18),
                _buildLineRow(lines[i]),
              ],
              const SizedBox(height: 14),
            ],
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.petrolLight,
                foregroundColor: AppColors.petrolAccent,
              ),
              onPressed: enabled ? onAddProduct : null,
              icon: const Icon(Icons.add_rounded, size: 22),
              label: const Text('+ Agregar producto'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineRow(RemissionLineDraft line) {
    final qtyText =
        '${_formatQty(line.amount)} ${_unitLabel(line.product.saleMethod)}';
    final unitPriceText = formatCurrency(line.unitPriceAtThatTime);
    final subtotalText = formatCurrency(line.subTotal);
    final isModifiedPrice =
        (line.unitPriceAtThatTime - line.product.suggestedPrice).abs() >= 0.005;
    final hasNote =
        line.description != null && line.description!.trim().isNotEmpty;

    return InkWell(
      onTap: enabled ? () => onEditLine(line) : null,
      borderRadius: const BorderRadius.all(Radius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.product.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '$qtyText × $unitPriceText',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                          fontFeatures: AppTextStyles.tabularFigures,
                        ),
                      ),
                      if (isModifiedPrice)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.petrolLight,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(5),
                            ),
                            border: Border.all(color: AppColors.petrolBorder),
                          ),
                          child: Text(
                            'Sug: ${formatCurrency(line.product.suggestedPrice)}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.petrolAccent,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (hasNote) ...[
                    const SizedBox(height: 4),
                    Text(
                      line.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  subtotalText,
                  style: AppTextStyles.amountMedium.copyWith(fontSize: 15.5),
                ),
                IconButton(
                  tooltip: 'Quitar partida',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  onPressed: enabled ? () => onRemoveLine(line.draftId) : null,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.dangerRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EvidenceSectionCard extends StatelessWidget {
  final DeviceActionState deviceState;
  final bool enabled;
  final VoidCallback onCaptureCamera;
  final VoidCallback onCaptureGallery;
  final VoidCallback onChangePhoto;
  final VoidCallback onRemovePhoto;

  const _EvidenceSectionCard({
    required this.deviceState,
    required this.enabled,
    required this.onCaptureCamera,
    required this.onCaptureGallery,
    required this.onChangePhoto,
    required this.onRemovePhoto,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: deviceState.isProcessingPhoto
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Procesando fotografía...',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            : deviceState.hasEvidencePhoto
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          border: Border.all(color: AppColors.borderNeutral),
                        ),
                        child: AppImageViewer(
                          path: deviceState.evidencePhotoPath,
                          height: 170,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(11),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: enabled ? onChangePhoto : null,
                              icon: const Icon(
                                Icons.photo_camera_outlined,
                                size: 18,
                              ),
                              label: const Text('Cambiar'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.dangerRed,
                              side: const BorderSide(
                                color: AppColors.dangerRed,
                              ),
                            ),
                            onPressed: enabled ? onRemovePhoto : null,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Quitar'),
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: enabled ? onCaptureCamera : null,
                          icon: const Icon(
                            Icons.camera_alt_outlined,
                            size: 19,
                            color: AppColors.petrolAccent,
                          ),
                          label: const Text('Tomar foto'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: enabled ? onCaptureGallery : null,
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 19,
                            color: AppColors.petrolAccent,
                          ),
                          label: const Text('Galería'),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _SellerSignatureCard extends StatelessWidget {
  final String? signaturePath;
  final bool hasSignature;
  final bool enabled;
  final VoidCallback onSignNow;
  final VoidCallback onRemove;

  const _SellerSignatureCard({
    required this.signaturePath,
    required this.hasSignature,
    required this.enabled,
    required this.onSignNow,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Firma del Vendedor',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: hasSignature
                        ? AppColors.successBg
                        : AppColors.scaffoldBg,
                    borderRadius: const BorderRadius.all(Radius.circular(7)),
                    border: hasSignature
                        ? null
                        : Border.all(color: AppColors.borderNeutral),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasSignature) ...[
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: AppColors.successGreen,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        hasSignature ? 'Lista' : 'Opcional',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: hasSignature
                              ? AppColors.successGreen
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (hasSignature) ...[
              Container(
                height: 88,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  border: Border.all(color: AppColors.borderNeutral),
                ),
                child: AppImageViewer(
                  path: signaturePath,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Firmada para esta nota',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: enabled ? onSignNow : null,
                    child: const Text('Repetir'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.dangerRed,
                    ),
                    onPressed: enabled ? onRemove : null,
                    child: const Text('Quitar'),
                  ),
                ],
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  border: Border.all(color: AppColors.borderNeutral),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Opcional: puedes guardar la remisión sin firma del vendedor o firmarla aquí.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: enabled ? onSignNow : null,
                icon: const Icon(
                  Icons.draw_outlined,
                  size: 19,
                  color: AppColors.petrolAccent,
                ),
                label: const Text('Firmar ahora (opcional)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClientSignatureCard extends StatelessWidget {
  final String? signaturePath;
  final bool hasSignature;
  final bool enabled;
  final VoidCallback onSignOrRepeat;

  const _ClientSignatureCard({
    required this.signaturePath,
    required this.hasSignature,
    required this.enabled,
    required this.onSignOrRepeat,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        side: BorderSide(
          color: hasSignature ? AppColors.successGreen : AppColors.petrolBorder,
          width: 1.4,
        ),
      ),
      child: InkWell(
        onTap: enabled ? onSignOrRepeat : null,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Firma del Cliente',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (hasSignature)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.all(Radius.circular(7)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.successGreen,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Firmado',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.successGreen,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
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
                        border: Border.all(color: AppColors.petrolBorder),
                      ),
                      child: const Text(
                        'Obligatoria',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (hasSignature) ...[
                Container(
                  height: 112,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                    border: Border.all(color: AppColors.borderNeutral),
                  ),
                  child: AppImageViewer(
                    path: signaturePath,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: enabled ? onSignOrRepeat : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Repetir'),
                  ),
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                    border: Border.all(color: AppColors.borderNeutral),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.draw_rounded,
                        size: 32,
                        color: AppColors.petrolAccent,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Solicita la firma de recibido al cliente',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: enabled ? onSignOrRepeat : null,
                        icon: const Icon(Icons.gesture_rounded, size: 20),
                        label: const Text('Pedir firma del cliente'),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Modal selector de clientes con búsqueda en tiempo real y alta rápida.
class _ClientSelectorSheet extends StatefulWidget {
  const _ClientSelectorSheet();

  @override
  State<_ClientSelectorSheet> createState() => _ClientSelectorSheetState();
}

class _ClientSelectorSheetState extends State<_ClientSelectorSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Client> _filter(List<Client> clients) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return clients;
    final cleanNum = q.startsWith('#') ? q.substring(1) : q;

    return clients.where((c) {
      return c.clientName.toLowerCase().contains(q) ||
          c.locationClient.toLowerCase().contains(q) ||
          c.identificationNumber.toString().contains(cleanNum);
    }).toList();
  }

  Future<void> _handleCreateNewClient() async {
    final tempClientBloc = di.sl<ClientBloc>();
    Object? result;
    try {
      result = await ClientFormSheet.show(
        context,
        clientBloc: tempClientBloc,
      );
    } finally {
      await tempClientBloc.close();
    }

    if (!mounted || result == null) return;

    if (result is Client) {
      context
          .read<RemformBloc>()
          .add(RefreshFormCatalogsEvent(autoSelectClient: result));
      Navigator.of(context).pop();
    } else {
      context.read<RemformBloc>().add(const RefreshFormCatalogsEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final remState = context.watch<RemformBloc>().state;
    final filtered = _filter(remState.availableClients);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: screenHeight * 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            16,
            AppSpacing.screenHorizontal,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Seleccionar cliente',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, ubicación o #...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.trim().isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 20),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        compact: true,
                        icon: Icons.people_outline_rounded,
                        title: remState.availableClients.isEmpty
                            ? 'Aún no tienes clientes registrados'
                            : 'Sin coincidencias para tu búsqueda',
                        subtitle: 'Puedes crear un cliente nuevo aquí mismo.',
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final client = filtered[index];
                          final isSelected =
                              remState.selectedClient?.id == client.id;
                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: const BorderRadius.all(
                                Radius.circular(12),
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? AppColors.petrolAccent
                                    : AppColors.borderNeutral,
                                width: isSelected ? 1.6 : 1,
                              ),
                            ),
                            child: ListTile(
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                              onTap: () {
                                context
                                    .read<RemformBloc>()
                                    .add(SelectClientEvent(client));
                                Navigator.of(context).pop();
                              },
                              leading: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.navyPrimary,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(7),
                                  ),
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
                              title: Text(
                                client.clientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                client.locationClient,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.petrolAccent,
                                    )
                                  : const Icon(Icons.chevron_right_rounded),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              SafeArea(
                top: false,
                child: FilledButton.icon(
                  onPressed: _handleCreateNewClient,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                  label: const Text('+ Nuevo cliente'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Modal selector de productos con búsqueda en tiempo real y alta rápida.
class _ProductSelectorSheet extends StatefulWidget {
  const _ProductSelectorSheet();

  @override
  State<_ProductSelectorSheet> createState() => _ProductSelectorSheetState();
}

class _ProductSelectorSheetState extends State<_ProductSelectorSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filter(List<Product> products) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return products;
    final cleanNum = q.startsWith('#') ? q.substring(1) : q;

    return products.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.identificationNumber.toString().contains(cleanNum);
    }).toList();
  }

  String _formatCurrency(double amount) {
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '\$$integerPart.${parts[1]}';
  }

  Future<void> _handleCreateNewProduct() async {
    final tempProductBloc = di.sl<ProductBloc>();
    Object? result;
    try {
      result = await ProductFormSheet.show(
        context,
        productBloc: tempProductBloc,
      );
    } finally {
      await tempProductBloc.close();
    }

    if (!mounted || result == null) return;

    context.read<RemformBloc>().add(const RefreshFormCatalogsEvent());
    if (result is Product) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final remState = context.watch<RemformBloc>().state;
    final filtered = _filter(remState.availableProducts);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: screenHeight * 0.78,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            16,
            AppSpacing.screenHorizontal,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Seleccionar producto',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Buscar producto o #...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.trim().isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 20),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        compact: true,
                        icon: Icons.inventory_2_outlined,
                        title: remState.availableProducts.isEmpty
                            ? 'Aún no tienes productos registrados'
                            : 'Sin productos para tu búsqueda',
                        subtitle: 'Agrega un nuevo producto para continuar.',
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final product = filtered[index];
                          return Card(
                            child: ListTile(
                              shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                              onTap: () => Navigator.of(context).pop(product),
                              leading: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.navyPrimary,
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(7),
                                  ),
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
                              title: Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${product.saleMethod.name} · ${_formatCurrency(product.suggestedPrice)}',
                                style: const TextStyle(
                                  fontFeatures: AppTextStyles.tabularFigures,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.add_circle_outline_rounded,
                                color: AppColors.petrolAccent,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              SafeArea(
                top: false,
                child: FilledButton.icon(
                  onPressed: _handleCreateNewProduct,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('+ Nuevo producto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
