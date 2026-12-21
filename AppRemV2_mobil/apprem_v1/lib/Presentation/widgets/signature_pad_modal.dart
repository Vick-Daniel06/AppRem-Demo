import 'dart:typed_data';

import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

/// Modal de captura de firma manuscrita que ocupa ~82% del alto de pantalla
/// bloqueando el scroll/arrastre de fondo (Sección 3 — UI_DESIGN_GUIDE.md).
class SignaturePadModal extends StatefulWidget {
  final SignatureOwner owner;
  final String? title;
  final String? subtitle;

  const SignaturePadModal({
    super.key,
    this.owner = SignatureOwner.client,
    this.title,
    this.subtitle,
  });

  /// Abre el modal inferior bloqueando el arrastre de fondo para no interferir
  /// con el trazo táctil. Devuelve los `Uint8List` PNG al aceptar o `null` si cancela.
  static Future<Uint8List?> show(
    BuildContext context, {
    SignatureOwner owner = SignatureOwner.client,
    String? title,
    String? subtitle,
  }) {
    return showModalBottomSheet<Uint8List>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) => SignaturePadModal(
        owner: owner,
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  State<SignaturePadModal> createState() => _SignaturePadModalState();
}

class _SignaturePadModalState extends State<SignaturePadModal> {
  late final SignatureController _controller;
  String? _validationError;
  bool _isExporting = false;

  String get _effectiveTitle {
    if (widget.title != null && widget.title!.trim().isNotEmpty) {
      return widget.title!.trim();
    }
    return widget.owner == SignatureOwner.seller
        ? 'Firma del Vendedor'
        : 'Firma del Cliente';
  }

  String get _effectiveSubtitle {
    if (widget.subtitle != null && widget.subtitle!.trim().isNotEmpty) {
      return widget.subtitle!.trim();
    }
    return widget.owner == SignatureOwner.seller
        ? 'Traza tu firma dentro del recuadro para tus notas de remisión.'
        : 'Solicita al cliente firmar de conformidad dentro del recuadro.';
  }

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3.0,
      penColor: const Color(0xFF111827),
      exportBackgroundColor: Colors.transparent,
      exportPenColor: const Color(0xFF111827),
      onDrawStart: () {
        if (_validationError != null && mounted) {
          setState(() => _validationError = null);
        }
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleClear() {
    if (_isExporting) return;
    _controller.clear();
    if (_validationError != null) {
      setState(() => _validationError = null);
    }
  }

  Future<void> _handleAccept() async {
    if (_isExporting) return;

    if (_controller.isEmpty) {
      setState(() {
        _validationError = 'Traza tu firma antes de aceptar';
      });
      return;
    }

    setState(() {
      _isExporting = true;
      _validationError = null;
    });

    try {
      final pngBytes = await _controller.toPngBytes();
      if (!mounted) return;

      if (pngBytes == null || pngBytes.isEmpty) {
        setState(() {
          _isExporting = false;
          _validationError = 'Traza tu firma antes de aceptar';
        });
        return;
      }

      Navigator.of(context).pop(pngBytes);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isExporting = false;
        _validationError =
            'No se pudo procesar la firma. Intenta trazarla nuevamente.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final hasError = _validationError != null;

    return SizedBox(
      height: screenHeight * 0.83,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          14,
          AppSpacing.screenHorizontal,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Encabezado: Título ("Firma del Cliente" o "Firma del Vendedor") + botón cerrar
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: AppColors.petrolLight,
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.draw_outlined,
                    color: AppColors.petrolAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _effectiveTitle,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navyPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _effectiveSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: _isExporting
                      ? null
                      : () => Navigator.of(context).pop(),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Lienzo de firma con línea guía sutil en la parte inferior
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSpacing.cardRadius),
                  ),
                  border: Border.all(
                    color: hasError
                        ? AppColors.dangerRed
                        : AppColors.borderNeutral,
                    width: hasError ? 1.6 : 1.0,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSpacing.cardRadius - 1),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          // Línea guía sutil debajo del trazo (no intercepta toques ni se exporta al PNG)
                          Positioned(
                            left: 28,
                            right: 28,
                            bottom: 42,
                            child: IgnorePointer(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text(
                                        '✕',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.borderNeutral,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Container(
                                          height: 1,
                                          color: AppColors.borderNeutral,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Firme sobre la línea guía',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Superficie táctil del paquete `signature`
                          Signature(
                            controller: _controller,
                            width: constraints.maxWidth,
                            height: constraints.maxHeight,
                            backgroundColor: Colors.transparent,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),

            // Aviso de validación inline en dangerRed cuando el lienzo está vacío
            if (hasError) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  border: Border.all(
                    color: AppColors.dangerRed,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.dangerRed,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _validationError!,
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

            const SizedBox(height: 14),

            // Acciones inferiores: "Limpiar" y "Aceptar firma"
            SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isExporting ? null : _handleClear,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      label: const Text('Limpiar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _isExporting ? null : _handleAccept,
                      icon: _isExporting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.surfaceWhite,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 20),
                      label: const Text('Aceptar firma'),
                    ),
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
