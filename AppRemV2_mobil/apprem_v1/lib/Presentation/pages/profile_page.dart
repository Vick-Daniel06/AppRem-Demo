import 'dart:ui' show PathMetric;

import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_event.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_state.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:apprem_v1/Presentation/widgets/app_image_viewer.dart';
import 'package:apprem_v1/Presentation/widgets/signature_pad_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Pantalla 2 — Perfil y Negocio (`AppRoutes.profile`, Tab 3).
/// Gestiona datos de `Account` (logo y nombre de empresa), `User` (nombre y firma
/// reutilizable del vendedor) y estado de respaldo/suscripción (Sección 4 — UI_DESIGN_GUIDE.md).
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const int _minNameLength = 2;
  static const int _maxNameLength = 100;

  final GlobalKey<FormState> _companyFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _sellerFormKey = GlobalKey<FormState>();

  late final TextEditingController _companyNameController;
  late final TextEditingController _sellerNameController;
  final FocusNode _companyFocusNode = FocusNode();
  final FocusNode _sellerFocusNode = FocusNode();

  AutovalidateMode _companyAutovalidate = AutovalidateMode.disabled;
  AutovalidateMode _sellerAutovalidate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final sessionState = context.read<SessionBloc>().state;
    _companyNameController = TextEditingController(
      text: sessionState.account?.companyName ?? '',
    );
    _sellerNameController = TextEditingController(
      text: sessionState.user?.userName ?? '',
    );
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _sellerNameController.dispose();
    _companyFocusNode.dispose();
    _sellerFocusNode.dispose();
    super.dispose();
  }

  String _normalizeText(String? raw) {
    return (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  String? _validateCompanyName(String? value) {
    final clean = _normalizeText(value);
    if (clean.isEmpty) {
      return 'El nombre del negocio es obligatorio.';
    }
    if (clean.length < _minNameLength) {
      return 'El nombre del negocio debe tener al menos 2 caracteres.';
    }
    if (clean.length > _maxNameLength) {
      return 'El nombre del negocio no puede exceder los 100 caracteres.';
    }
    return null;
  }

  String? _validateSellerName(String? value, {required bool hasExistingName}) {
    final raw = value ?? '';
    final clean = _normalizeText(raw);

    if (raw.isNotEmpty && clean.isEmpty) {
      return 'El nombre del vendedor no puede contener solo espacios.';
    }
    if (clean.isEmpty) {
      if (!hasExistingName) {
        return 'Ingresa el nombre del vendedor (mínimo 2 caracteres).';
      }
      return null;
    }
    if (clean.length < _minNameLength) {
      return 'El nombre del vendedor debe tener al menos 2 caracteres.';
    }
    if (clean.length > _maxNameLength) {
      return 'El nombre del vendedor no puede exceder los 100 caracteres.';
    }
    return null;
  }

  void _handleSaveCompanyName() {
    FocusScope.of(context).unfocus();
    if (!(_companyFormKey.currentState?.validate() ?? false)) {
      setState(() {
        _companyAutovalidate = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    final cleanName = _normalizeText(_companyNameController.text);
    context.read<SessionBloc>().add(
          UpdateCompanyProfileEvent(companyName: cleanName),
        );
  }

  void _handleSaveSellerName({required bool hasExistingName}) {
    FocusScope.of(context).unfocus();
    if (!(_sellerFormKey.currentState?.validate() ?? false)) {
      setState(() {
        _sellerAutovalidate = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    final cleanName = _normalizeText(_sellerNameController.text);
    if (cleanName.isEmpty && hasExistingName) {
      context.read<SessionBloc>().add(
            const UpdateSellerNameEvent(clearUserName: true),
          );
      return;
    }

    context.read<SessionBloc>().add(
          UpdateSellerNameEvent(userName: cleanName),
        );
  }

  Future<void> _showPickLogoSheet() async {
    FocusScope.of(context).unfocus();
    final source = await showModalBottomSheet<ImageCaptureSource>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (sheetContext) {
        return SafeArea(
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
                        'Seleccionar logotipo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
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
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.petrolLight,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.petrolAccent,
                    ),
                  ),
                  title: const Text(
                    'Tomar foto con la cámara',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Capturar fotografía ahora'),
                  onTap: () => Navigator.of(sheetContext)
                      .pop(ImageCaptureSource.camera),
                ),
                const SizedBox(height: 4),
                ListTile(
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.petrolLight,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.petrolAccent,
                    ),
                  ),
                  title: const Text(
                    'Elegir desde la galería',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Usar una imagen PNG o JPG guardada'),
                  onTap: () => Navigator.of(sheetContext)
                      .pop(ImageCaptureSource.gallery),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || source == null) return;
    context.read<SessionBloc>().add(PickCompanyLogoEvent(source));
  }

  Future<void> _confirmRemoveLogo() async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          '¿Quitar logotipo?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'El logotipo dejará de aparecer en tus próximas notas de remisión. Tus notas anteriores conservarán su imagen original.',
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
            child: const Text('Quitar logo'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    context.read<SessionBloc>().add(const RemoveCompanyLogoEvent());
  }

  Future<void> _openSellerSignaturePad() async {
    FocusScope.of(context).unfocus();
    final pngBytes = await SignaturePadModal.show(
      context,
      owner: SignatureOwner.seller,
    );
    if (!mounted || pngBytes == null) return;
    context.read<SessionBloc>().add(SaveSellerSignatureEvent(pngBytes));
  }

  Future<void> _confirmRemoveSignature() async {
    FocusScope.of(context).unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          '¿Eliminar firma guardada?',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'Deberás volver a configurar tu firma o firmar manualmente al crear nuevas notas de remisión.',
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
    context.read<SessionBloc>().add(const RemoveSellerSignatureEvent());
  }

  Future<void> _showCloudSyncInfoDialog() async {
    FocusScope.of(context).unfocus();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.petrolLight,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.cloud_sync_outlined,
            color: AppColors.petrolAccent,
            size: 26,
          ),
        ),
        title: const Text(
          'Respaldo en la nube próximamente',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.navyPrimary,
          ),
        ),
        content: const Text(
          'La sincronización en la nube y vinculación de suscripción estarán disponibles próximamente.\n\nMientras tanto, tus clientes, productos, firmas y notas de remisión se guardan de forma segura en este dispositivo.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  String _formatDateDdMmYyyy(DateTime utcOrLocal) {
    final local = utcOrLocal.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    return '$day/$month/$year';
  }

  void _syncControllersIfUnfocused(SessionState state) {
    final latestCompany = state.account?.companyName ?? '';
    if (!_companyFocusNode.hasFocus &&
        _companyNameController.text != latestCompany) {
      _companyNameController.text = latestCompany;
    }

    final latestSeller = state.user?.userName ?? '';
    if (!_sellerFocusNode.hasFocus &&
        _sellerNameController.text != latestSeller) {
      _sellerNameController.text = latestSeller;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SessionBloc, SessionState>(
      // Regla 5 (Sección 1 — UI_DESIGN_GUIDE.md): evitar repetir SnackBars en SessionState
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage ||
          prev.successMessage != curr.successMessage,
      listener: (context, state) {
        if (state.status == SessionStatus.error && state.errorMessage != null) {
          AppFeedback.showError(context, state.errorMessage!);
        } else if (state.successMessage != null) {
          AppFeedback.showSuccess(context, state.successMessage!);
        }
      },
      builder: (context, state) {
        _syncControllersIfUnfocused(state);

        final account = state.account;
        final user = state.user;
        final isBusy = state.isBusy;

        final logoPath = account?.companyLogoUrl?.trim();
        final hasLogo = logoPath != null && logoPath.isNotEmpty;

        final signaturePath = user?.userSignatureUrl?.trim();
        final hasSignature = signaturePath != null && signaturePath.isNotEmpty;

        final savedSellerName = user?.userName?.trim();
        final hasExistingSellerName =
            savedSellerName != null && savedSellerName.isNotEmpty;

        final email = user?.email?.trim();
        final hasEmail = email != null && email.isNotEmpty;

        final hasActiveSub = state.hasActiveSubscription;
        final expirationDate = account?.subscriptionExpiration;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Perfil y Negocio'),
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
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sectionGap,
              AppSpacing.screenHorizontal,
              28,
            ),
            children: [
              // ===============================================================
              // TARJETA 1: MI NEGOCIO (Account)
              // ===============================================================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionHeader(
                        icon: Icons.storefront_outlined,
                        title: 'Mi Negocio',
                        subtitle: 'Logotipo y nombre comercial en tus notas PDF',
                      ),
                      const SizedBox(height: 16),

                      // Bloque de Logotipo (72x72) + botones "Cambiar logo" y "Quitar"
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: AppColors.petrolLight,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(14),
                              ),
                              border: Border.all(
                                color: AppColors.borderNeutral,
                                width: 1,
                              ),
                            ),
                            child: AppImageViewer(
                              path: logoPath,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(13),
                              ),
                              placeholder: _BusinessInitialsPlaceholder(
                                companyName: account?.companyName,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Logotipo de la empresa',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Formato PNG o JPG',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onPressed:
                                          isBusy ? null : _showPickLogoSheet,
                                      icon: const Icon(
                                        Icons.photo_camera_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Cambiar logo'),
                                    ),
                                    if (hasLogo)
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.dangerRed,
                                          minimumSize: const Size(0, 40),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          side: const BorderSide(
                                            color: AppColors.dangerRed,
                                            width: 1,
                                          ),
                                          textStyle: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        onPressed:
                                            isBusy ? null : _confirmRemoveLogo,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Quitar'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1),
                      ),

                      // Formulario Nombre de la empresa
                      Form(
                        key: _companyFormKey,
                        autovalidateMode: _companyAutovalidate,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _companyNameController,
                              focusNode: _companyFocusNode,
                              enabled: !isBusy,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _handleSaveCompanyName(),
                              decoration: const InputDecoration(
                                labelText: 'Nombre de la empresa *',
                                hintText: 'Ej. Materiales y Aceros del Norte',
                                prefixIcon: Icon(Icons.business_rounded),
                              ),
                              validator: _validateCompanyName,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed:
                                  isBusy ? null : _handleSaveCompanyName,
                              icon: const Icon(Icons.save_outlined, size: 19),
                              label: const Text('Guardar nombre de empresa'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sectionGap),

              // ===============================================================
              // TARJETA 2: DATOS DEL VENDEDOR (User + Firma fija reutilizable)
              // ===============================================================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionHeader(
                        icon: Icons.badge_outlined,
                        title: 'Datos del Vendedor',
                        subtitle: 'Nombre y firma fija para agilizar tus entregas',
                      ),
                      const SizedBox(height: 16),

                      // Formulario Nombre del vendedor
                      Form(
                        key: _sellerFormKey,
                        autovalidateMode: _sellerAutovalidate,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _sellerNameController,
                              focusNode: _sellerFocusNode,
                              enabled: !isBusy,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _handleSaveSellerName(
                                hasExistingName: hasExistingSellerName,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Nombre del vendedor',
                                hintText: 'Ej. Carlos Méndez',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                              validator: (value) => _validateSellerName(
                                value,
                                hasExistingName: hasExistingSellerName,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: isBusy
                                  ? null
                                  : () => _handleSaveSellerName(
                                        hasExistingName: hasExistingSellerName,
                                      ),
                              icon: const Icon(Icons.save_outlined, size: 19),
                              label: const Text('Guardar nombre del vendedor'),
                            ),
                          ],
                        ),
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Divider(height: 1),
                      ),

                      // Bloque Firma del vendedor (reutilizable)
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Firma del vendedor',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: hasSignature
                                  ? AppColors.successBg
                                  : AppColors.warningBg,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(8),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  hasSignature
                                      ? Icons.check_circle_rounded
                                      : Icons.info_outline_rounded,
                                  size: 14,
                                  color: hasSignature
                                      ? AppColors.successGreen
                                      : AppColors.warningAmber,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  hasSignature ? 'Firmado' : 'Sin firma',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hasSignature
                                        ? AppColors.successGreen
                                        : AppColors.warningAmber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Se usará automáticamente al crear nuevas notas de remisión.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (hasSignature) ...[
                        // Recuadro blanco con borde punteado mostrando la firma
                        CustomPaint(
                          painter: const _DashedRoundedBorderPainter(
                            color: AppColors.borderNeutral,
                            radius: 12,
                            strokeWidth: 1.4,
                            dashLength: 6,
                            dashGap: 4,
                          ),
                          child: Container(
                            height: 124,
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceWhite,
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                            child: AppImageViewer(
                              path: signaturePath,
                              fit: BoxFit.contain,
                              placeholder: const Center(
                                child: Text(
                                  'No se pudo cargar la vista previa de la firma',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed:
                                    isBusy ? null : _openSellerSignaturePad,
                                icon: const Icon(
                                  Icons.draw_outlined,
                                  size: 18,
                                ),
                                label: const Text('Cambiar firma'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.dangerRed,
                                side: const BorderSide(
                                  color: AppColors.dangerRed,
                                  width: 1,
                                ),
                              ),
                              onPressed:
                                  isBusy ? null : _confirmRemoveSignature,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              label: const Text('Eliminar'),
                            ),
                          ],
                        ),
                      ] else ...[
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: isBusy ? null : _openSellerSignaturePad,
                          icon: const Icon(Icons.draw_rounded, size: 20),
                          label: const Text('Crear mi firma'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sectionGap),

              // ===============================================================
              // TARJETA 3: RESPALDO EN LA NUBE Y SUSCRIPCIÓN (Promote / RevenueCat)
              // ===============================================================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _SectionHeader(
                        icon: Icons.cloud_outlined,
                        title: 'Respaldo en la Nube y Suscripción',
                        subtitle: 'Estado de tu cuenta y sincronización remota',
                      ),
                      const SizedBox(height: 14),

                      // Badge claro de estado actual
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: hasActiveSub
                              ? AppColors.successBg
                              : AppColors.scaffoldBg,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(12),
                          ),
                          border: Border.all(
                            color: hasActiveSub
                                ? AppColors.successGreen
                                : AppColors.borderNeutral,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              hasActiveSub
                                  ? Icons.verified_rounded
                                  : Icons.smartphone_rounded,
                              size: 20,
                              color: hasActiveSub
                                  ? AppColors.successGreen
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                hasActiveSub && expirationDate != null
                                    ? 'Activa hasta ${_formatDateDdMmYyyy(expirationDate)}'
                                    : 'Cuenta Local (Sin respaldo)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: hasActiveSub
                                      ? AppColors.successGreen
                                      : AppColors.textPrimary,
                                  fontFeatures: AppTextStyles.tabularFigures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Correo vinculado (solo lectura) si existe user.email
                      if (hasEmail) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceWhite,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(12),
                            ),
                            border: Border.all(
                              color: AppColors.borderNeutral,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                size: 19,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Correo vinculado',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Botón destacado en petrolAccent
                      FilledButton.icon(
                        onPressed: isBusy ? null : _showCloudSyncInfoDialog,
                        icon: const Icon(
                          Icons.cloud_sync_outlined,
                          size: 20,
                        ),
                        label: const Text(
                          'Vincular cuenta y activar respaldo',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: const BoxDecoration(
            color: AppColors.petrolLight,
            borderRadius: BorderRadius.all(Radius.circular(11)),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: AppColors.petrolAccent,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navyPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BusinessInitialsPlaceholder extends StatelessWidget {
  final String? companyName;

  const _BusinessInitialsPlaceholder({required this.companyName});

  String _extractInitials(String? raw) {
    final clean = (raw ?? '').trim();
    if (clean.isEmpty) return 'MN';
    final parts = clean
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'MN';
    if (parts.length == 1) {
      final word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.petrolLight,
      alignment: Alignment.center,
      child: Text(
        _extractInitials(companyName),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.navyPrimary,
        ),
      ),
    );
  }
}

/// Dibuja un borde redondeado punteado limpio para el recuadro de la firma.
class _DashedRoundedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double dashGap;

  const _DashedRoundedBorderPainter({
    required this.color,
    this.radius = 12,
    this.strokeWidth = 1.4,
    this.dashLength = 6,
    this.dashGap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final fullPath = Path()..addRRect(rrect);
    final dashedPath = Path();

    for (final PathMetric metric in fullPath.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        dashedPath.addPath(metric.extractPath(distance, next), Offset.zero);
        distance += dashLength + dashGap;
      }
    }

    canvas.drawPath(dashedPath, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.dashGap != dashGap;
  }
}
