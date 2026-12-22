import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_event.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_state.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resultado tipado al confirmar la creación o edición de una partida en la nota.
class LineItemEditorResult {
  final Product product;
  final String? draftId;
  final double amount;
  final double unitPriceAtThatTime;
  final String? description;

  const LineItemEditorResult({
    required this.product,
    this.draftId,
    required this.amount,
    required this.unitPriceAtThatTime,
    this.description,
  });
}

/// BottomSheet para agregar o editar un renglón dentro de `CreateRemissionPage`
/// (Sección 1, Sección 2 y Sección 3 — UI_DESIGN_GUIDE.md).
class LineItemEditorSheet extends StatefulWidget {
  final Product product;
  final RemissionLineDraft? existingDraft;
  final bool dispatchToBloc;

  const LineItemEditorSheet({
    super.key,
    required this.product,
    this.existingDraft,
    this.dispatchToBloc = true,
  });

  /// Abre el editor de partida. Si existe un [RemformBloc] activo (o se envía [remformBloc])
  /// y [dispatchToBloc] es `true`, despacha automáticamente [AddRemissionLineEvent]
  /// o [UpdateRemissionLineEvent] al confirmar y devuelve [LineItemEditorResult].
  static Future<LineItemEditorResult?> show(
    BuildContext context, {
    required Product product,
    RemissionLineDraft? existingDraft,
    RemformBloc? remformBloc,
    bool dispatchToBloc = true,
  }) {
    RemformBloc? resolvedBloc = remformBloc;
    if (resolvedBloc == null) {
      try {
        resolvedBloc = context.read<RemformBloc>();
      } catch (_) {
        resolvedBloc = null;
      }
    }

    return showModalBottomSheet<LineItemEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) {
        final sheet = LineItemEditorSheet(
          product: existingDraft?.product ?? product,
          existingDraft: existingDraft,
          dispatchToBloc: dispatchToBloc && resolvedBloc != null,
        );

        if (resolvedBloc != null) {
          return BlocProvider<RemformBloc>.value(
            value: resolvedBloc,
            child: sheet,
          );
        }
        return sheet;
      },
    );
  }

  @override
  State<LineItemEditorSheet> createState() => _LineItemEditorSheetState();
}

class _LineItemEditorSheetState extends State<LineItemEditorSheet> {
  static const int _maxNoteLength = 250;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _unitPriceController;
  late final TextEditingController _noteController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  bool get _isEditing => widget.existingDraft != null;

  bool get _allowsDecimals =>
      widget.product.saleMethod == SaleMethod.Peso ||
      widget.product.saleMethod == SaleMethod.Metro;

  String get _unitSuffix => switch (widget.product.saleMethod) {
        SaleMethod.Unidad => 'uds',
        SaleMethod.Peso => 'kg',
        SaleMethod.Metro => 'm',
      };

  String get _saleMethodChipLabel {
    final method = widget.product.saleMethod;
    if (method == SaleMethod.Peso && widget.product.weightKg != null) {
      return 'Peso (${_formatQuantity(widget.product.weightKg!)} kg)';
    }
    return method.name;
  }

  @override
  void initState() {
    super.initState();
    final draft = widget.existingDraft;

    final initialAmountText = draft != null
        ? _formatQuantity(draft.amount)
        : (widget.product.saleMethod == SaleMethod.Unidad ? '1' : '');

    final initialPriceValue =
        draft?.unitPriceAtThatTime ?? widget.product.suggestedPrice;

    _amountController = TextEditingController(text: initialAmountText);
    _unitPriceController = TextEditingController(
      text: initialPriceValue.toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: draft?.description ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _unitPriceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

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

  double? _parseNumber(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().replaceAll(',', '.');
    if (clean.isEmpty) return null;
    return double.tryParse(clean);
  }

  double get _liveSubtotal {
    final amount = _parseNumber(_amountController.text);
    final price = _parseNumber(_unitPriceController.text);
    if (amount == null ||
        price == null ||
        !amount.isFinite ||
        !price.isFinite ||
        amount <= 0 ||
        price < 0) {
      return 0.0;
    }
    final raw = amount * price;
    if (!raw.isFinite) return 0.0;
    return (raw * 100).roundToDouble() / 100;
  }

  bool get _isPriceModified {
    final currentPrice = _parseNumber(_unitPriceController.text);
    if (currentPrice == null || !currentPrice.isFinite || currentPrice < 0) {
      return false;
    }
    return (currentPrice - widget.product.suggestedPrice).abs() >= 0.005;
  }

  String? _validateAmount(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Ingresa la cantidad.';
    }
    final parsed = _parseNumber(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Ingresa una cantidad numérica válida.';
    }
    if (parsed <= 0) {
      return 'La cantidad debe ser mayor a 0.';
    }
    if (!_allowsDecimals && parsed != parsed.roundToDouble()) {
      return 'Para venta por unidad, ingresa una cantidad entera.';
    }
    return null;
  }

  String? _validateUnitPrice(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Ingresa el precio unitario para esta nota.';
    }
    final parsed = _parseNumber(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Ingresa un monto numérico válido.';
    }
    if (parsed < 0) {
      return 'El precio unitario no puede ser negativo.';
    }
    return null;
  }

  String? _validateNote(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > _maxNoteLength) {
      return 'La nota no puede exceder los 250 caracteres.';
    }
    return null;
  }

  void _handleConfirm() {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    final parsedAmount = _parseNumber(_amountController.text)!;
    final parsedPrice = _parseNumber(_unitPriceController.text)!;
    final trimmedNote = _noteController.text.trim();
    final effectiveNote = trimmedNote.isEmpty ? null : trimmedNote;

    if (widget.dispatchToBloc) {
      final bloc = context.read<RemformBloc>();
      if (_isEditing) {
        bloc.add(
          UpdateRemissionLineEvent(
            draftId: widget.existingDraft!.draftId,
            amount: parsedAmount,
            unitPriceAtThatTime: parsedPrice,
            description: effectiveNote,
            clearDescription: effectiveNote == null,
          ),
        );
      } else {
        bloc.add(
          AddRemissionLineEvent(
            product: widget.product,
            amount: parsedAmount,
            unitPriceAtThatTime: parsedPrice,
            description: effectiveNote,
          ),
        );
      }
    }

    Navigator.of(context).pop(
      LineItemEditorResult(
        product: widget.product,
        draftId: widget.existingDraft?.draftId,
        amount: parsedAmount,
        unitPriceAtThatTime: parsedPrice,
        description: effectiveNote,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final suggestedPriceText = _formatCurrency(widget.product.suggestedPrice);
    final subtotalText = _formatCurrency(_liveSubtotal);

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
              // Encabezado del modal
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
                          ? Icons.edit_outlined
                          : Icons.add_shopping_cart_rounded,
                      color: AppColors.petrolAccent,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isEditing
                          ? 'Editar partida'
                          : 'Agregar producto a la nota',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Tarjeta de referencia del producto elegido y su precio sugerido original
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  border: Border.all(
                    color: AppColors.petrolBorder,
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.product.identificationNumber > 0) ...[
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
                              '#${widget.product.identificationNumber}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.surfaceWhite,
                                fontFeatures: AppTextStyles.tabularFigures,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            widget.product.name,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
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
                              Radius.circular(6),
                            ),
                            border: Border.all(color: AppColors.petrolBorder),
                          ),
                          child: Text(
                            _saleMethodChipLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navyPrimary,
                              fontFeatures: AppTextStyles.tabularFigures,
                            ),
                          ),
                        ),
                        Text(
                          'Precio sugerido: $suggestedPriceText',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            fontFeatures: AppTextStyles.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Campo 1: Cantidad (teclado decimal si es Peso/Metro, numérico si es Unidad)
              TextFormField(
                controller: _amountController,
                autofocus: !_isEditing,
                keyboardType: _allowsDecimals
                    ? const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      )
                    : const TextInputType.numberWithOptions(
                        decimal: false,
                        signed: true,
                      ),
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontFeatures: AppTextStyles.tabularFigures,
                ),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Cantidad ($_unitSuffix) *',
                  hintText: _allowsDecimals ? 'Ej. 2.5' : 'Ej. 1',
                  suffixText: _unitSuffix,
                  prefixIcon: const Icon(Icons.production_quantity_limits),
                ),
                validator: _validateAmount,
              ),
              const SizedBox(height: 14),

              // Campo 2: Precio unitario para esta nota (prellenado con suggestedPrice)
              TextFormField(
                controller: _unitPriceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontFeatures: AppTextStyles.tabularFigures,
                ),
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Precio unitario para esta nota *',
                  hintText: '0.00',
                  prefixText: '\$ ',
                  prefixIcon: Icon(Icons.sell_outlined),
                ),
                validator: _validateUnitPrice,
              ),
              const SizedBox(height: 14),

              // Campo 3: Nota opcional (máx. 250 caracteres con contador)
              TextFormField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                maxLines: 2,
                minLines: 1,
                maxLength: _maxNoteLength,
                maxLengthEnforcement: MaxLengthEnforcement.none,
                onFieldSubmitted: (_) => _handleConfirm(),
                decoration: const InputDecoration(
                  labelText: 'Nota de la partida (opcional)',
                  hintText: 'Ej. Corte a medida, entrega en obra...',
                  prefixIcon: Icon(Icons.sticky_note_2_outlined),
                ),
                validator: _validateNote,
              ),
              const SizedBox(height: 12),

              // Barra de Subtotal en vivo
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.petrolLight,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  border: Border.all(color: AppColors.petrolBorder, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Subtotal en vivo',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                          if (_isPriceModified)
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text(
                                'Precio ajustado respecto al sugerido',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.petrolAccent,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      subtotalText,
                      style: AppTextStyles.amountLarge.copyWith(
                        fontSize: 20,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Acciones inferiores
              SafeArea(
                top: false,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _handleConfirm,
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          _isEditing ? 'Guardar cambios' : 'Agregar partida',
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
  }
}
