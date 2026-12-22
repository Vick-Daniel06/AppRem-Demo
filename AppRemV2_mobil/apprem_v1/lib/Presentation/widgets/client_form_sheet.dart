import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_event.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_state.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// BottomSheet reutilizable para Crear o Editar un cliente
/// (Sección 1, Sección 2 y Sección 3 — UI_DESIGN_GUIDE.md).
class ClientFormSheet extends StatefulWidget {
  final Client? initialClient;

  const ClientFormSheet({
    super.key,
    this.initialClient,
  });

  /// Abre el formulario modal proveyendo el [ClientBloc] activo vía `BlocProvider.value`.
  /// Devuelve el [Client] recién creado (`lastCreatedClient`), `true` al editar, o `null` si se cancela.
  static Future<Object?> show(
    BuildContext context, {
    Client? initialClient,
    ClientBloc? clientBloc,
  }) {
    final resolvedBloc = clientBloc ?? context.read<ClientBloc>();
    return showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) => BlocProvider<ClientBloc>.value(
        value: resolvedBloc,
        child: ClientFormSheet(initialClient: initialClient),
      ),
    );
  }

  @override
  State<ClientFormSheet> createState() => _ClientFormSheetState();
}

class _ClientFormSheetState extends State<ClientFormSheet> {
  static const int _minLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxLocationLength = 200;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _didSubmit = false;
  String? _inlineErrorMessage;

  bool get _isEditing => widget.initialClient != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialClient?.clientName ?? '',
    );
    _locationController = TextEditingController(
      text: widget.initialClient?.locationClient ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String _normalizeText(String? raw) {
    return (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  String? _validateName(String? value) {
    final clean = _normalizeText(value);
    if (clean.isEmpty) {
      return 'Ingresa el nombre del cliente.';
    }
    if (clean.length < _minLength) {
      return 'El nombre debe tener al menos 2 caracteres.';
    }
    if (clean.length > _maxNameLength) {
      return 'El nombre no puede exceder los 100 caracteres.';
    }
    return null;
  }

  String? _validateLocation(String? value) {
    final clean = _normalizeText(value);
    if (clean.isEmpty) {
      return 'Ingresa la ubicación o dirección del cliente.';
    }
    if (clean.length < _minLength) {
      return 'La ubicación debe tener al menos 2 caracteres.';
    }
    if (clean.length > _maxLocationLength) {
      return 'La ubicación no puede exceder los 200 caracteres.';
    }
    return null;
  }

  void _handleSubmit() {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    final cleanName = _normalizeText(_nameController.text);
    final cleanLocation = _normalizeText(_locationController.text);

    if (_isEditing) {
      setState(() {
        _didSubmit = true;
        _inlineErrorMessage = null;
      });
      context.read<ClientBloc>().add(
            UpdateClientEvent(
              currentClient: widget.initialClient!,
              clientName: cleanName,
              locationClient: cleanLocation,
            ),
          );
      return;
    }

    final accountId = context.read<SessionBloc>().state.account?.id;
    if (accountId == null || accountId.trim().isEmpty) {
      const msg = 'No se encontró una cuenta activa para registrar el cliente.';
      setState(() => _inlineErrorMessage = msg);
      AppFeedback.showError(context, msg);
      return;
    }

    setState(() {
      _didSubmit = true;
      _inlineErrorMessage = null;
    });

    context.read<ClientBloc>().add(
          CreateClientEvent(
            accountId: accountId,
            clientName: cleanName,
            locationClient: cleanLocation,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<ClientBloc, ClientState>(
      listenWhen: (prev, curr) =>
          _didSubmit &&
          (prev.status != curr.status ||
              prev.errorMessage != curr.errorMessage ||
              prev.successMessage != curr.successMessage),
      listener: (context, state) {
        if (state.status == ClientStatus.error && state.errorMessage != null) {
          setState(() {
            _didSubmit = false;
            _inlineErrorMessage = state.errorMessage;
          });
          AppFeedback.showError(context, state.errorMessage!);
          return;
        }

        if (state.status == ClientStatus.loaded &&
            state.successMessage != null) {
          _didSubmit = false;
          AppFeedback.showSuccess(context, state.successMessage!);
          final result = _isEditing ? true : (state.lastCreatedClient ?? true);
          Navigator.of(context).pop(result);
        }
      },
      builder: (context, state) {
        final isSubmitting = state.status == ClientStatus.submitting;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              16,
              AppSpacing.screenHorizontal,
              20,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Encabezado del BottomSheet
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.petrolLight,
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          _isEditing
                              ? Icons.edit_location_alt_outlined
                              : Icons.person_add_alt_1_outlined,
                          color: AppColors.petrolAccent,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isEditing ? 'Editar cliente' : 'Nuevo cliente',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isEditing
                                  ? 'Cliente #${widget.initialClient!.identificationNumber}'
                                  : 'Registra nombre y ubicación para tus remisiones',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                fontFeatures: AppTextStyles.tabularFigures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Campo 1: Nombre del cliente
                  TextFormField(
                    controller: _nameController,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del cliente *',
                      hintText: 'Ej. Ferretería San José',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: _validateName,
                  ),
                  const SizedBox(height: 14),

                  // Campo 2: Ubicación del cliente
                  TextFormField(
                    controller: _locationController,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLines: 2,
                    minLines: 1,
                    onFieldSubmitted: (_) => _handleSubmit(),
                    decoration: const InputDecoration(
                      labelText: 'Ubicación / Dirección *',
                      hintText: 'Ej. Av. Juárez 140, Col. Centro',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: _validateLocation,
                  ),

                  if (_inlineErrorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(10),
                        ),
                        border: Border.all(color: AppColors.dangerRed),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.dangerRed,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineErrorMessage!,
                              style: const TextStyle(
                                color: AppColors.dangerRed,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Botones de acción
                  SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: isSubmitting ? null : _handleSubmit,
                            icon: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.surfaceWhite,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 20),
                            label: Text(
                              _isEditing
                                  ? 'Guardar cambios'
                                  : 'Guardar cliente',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
