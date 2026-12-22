import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_event.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_state.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// BottomSheet reutilizable para Crear o Editar un producto
/// (Sección 1, Sección 2 y Sección 3 — UI_DESIGN_GUIDE.md).
class ProductFormSheet extends StatefulWidget {
  final Product? initialProduct;

  const ProductFormSheet({
    super.key,
    this.initialProduct,
  });

  /// Abre el formulario modal proveyendo el [ProductBloc] activo vía `BlocProvider.value`.
  /// Devuelve el [Product] recién creado (`lastCreatedProduct`), `true` al editar, o `null` si se cancela.
  static Future<Object?> show(
    BuildContext context, {
    Product? initialProduct,
    ProductBloc? productBloc,
  }) {
    final resolvedBloc = productBloc ?? context.read<ProductBloc>();
    return showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceWhite,
      builder: (_) => BlocProvider<ProductBloc>.value(
        value: resolvedBloc,
        child: ProductFormSheet(initialProduct: initialProduct),
      ),
    );
  }

  @override
  State<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<ProductFormSheet> {
  static const int _minNameLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxDescriptionLength = 300;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _weightController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  late SaleMethod _selectedSaleMethod;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  bool _didSubmit = false;
  String? _inlineErrorMessage;

  bool get _isEditing => widget.initialProduct != null;
  bool get _isPeso => _selectedSaleMethod == SaleMethod.Peso;

  @override
  void initState() {
    super.initState();
    final product = widget.initialProduct;
    _selectedSaleMethod = product?.saleMethod ?? SaleMethod.Unidad;
    _nameController = TextEditingController(text: product?.name ?? '');
    _weightController = TextEditingController(
      text: product?.weightKg != null
          ? _formatInitialDecimal(product!.weightKg!)
          : '',
    );
    _priceController = TextEditingController(
      text: product != null
          ? product.suggestedPrice.toStringAsFixed(2)
          : '',
    );
    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatInitialDecimal(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String _normalizeText(String? raw) {
    return (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  double? _parseNumber(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().replaceAll(',', '.');
    if (clean.isEmpty) return null;
    return double.tryParse(clean);
  }

  String? _validateName(String? value) {
    final clean = _normalizeText(value);
    if (clean.isEmpty) {
      return 'Ingresa el nombre del producto.';
    }
    if (clean.replaceAll(' ', '').length < _minNameLength) {
      return 'El nombre debe tener al menos 2 caracteres.';
    }
    if (clean.length > _maxNameLength) {
      return 'El nombre no puede exceder los 100 caracteres.';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Ingresa el precio sugerido (mayor o igual a 0).';
    }
    final parsed = _parseNumber(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Ingresa un precio numérico válido.';
    }
    if (parsed < 0) {
      return 'El precio sugerido no puede ser negativo.';
    }
    return null;
  }

  String? _validateWeight(String? value) {
    if (!_isPeso) return null;
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Ingresa el peso referencial en kilogramos.';
    }
    final parsed = _parseNumber(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Ingresa un peso numérico válido (ej. 1.5).';
    }
    if (parsed <= 0) {
      return 'El peso referencial debe ser mayor a 0 kg.';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.length > _maxDescriptionLength) {
      return 'La descripción no puede exceder los 300 caracteres.';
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
    final parsedPrice = _parseNumber(_priceController.text)!;
    final parsedWeight = _isPeso ? _parseNumber(_weightController.text) : null;
    final cleanDescription = _descriptionController.text.trim();

    if (_isEditing) {
      setState(() {
        _didSubmit = true;
        _inlineErrorMessage = null;
      });
      context.read<ProductBloc>().add(
            UpdateProductEvent(
              currentProduct: widget.initialProduct!,
              name: cleanName,
              saleMethod: _selectedSaleMethod,
              weightKg: _isPeso ? parsedWeight : null,
              suggestedPrice: parsedPrice,
              description: cleanDescription.isEmpty ? null : cleanDescription,
              clearWeight: !_isPeso,
              clearDescription: cleanDescription.isEmpty,
            ),
          );
      return;
    }

    final accountId = context.read<SessionBloc>().state.account?.id;
    if (accountId == null || accountId.trim().isEmpty) {
      const msg =
          'No se encontró una cuenta activa para registrar el producto.';
      setState(() => _inlineErrorMessage = msg);
      AppFeedback.showError(context, msg);
      return;
    }

    setState(() {
      _didSubmit = true;
      _inlineErrorMessage = null;
    });

    context.read<ProductBloc>().add(
          CreateProductEvent(
            accountId: accountId,
            name: cleanName,
            saleMethod: _selectedSaleMethod,
            weightKg: _isPeso ? parsedWeight : null,
            suggestedPrice: parsedPrice,
            description: cleanDescription.isEmpty ? null : cleanDescription,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<ProductBloc, ProductState>(
      listenWhen: (prev, curr) =>
          _didSubmit &&
          (prev.status != curr.status ||
              prev.errorMessage != curr.errorMessage ||
              prev.successMessage != curr.successMessage),
      listener: (context, state) {
        if (state.status == ProductStatus.error && state.errorMessage != null) {
          setState(() {
            _didSubmit = false;
            _inlineErrorMessage = state.errorMessage;
          });
          AppFeedback.showError(context, state.errorMessage!);
          return;
        }

        if (state.status == ProductStatus.loaded &&
            state.successMessage != null) {
          _didSubmit = false;
          AppFeedback.showSuccess(context, state.successMessage!);
          final result = _isEditing ? true : (state.lastCreatedProduct ?? true);
          Navigator.of(context).pop(result);
        }
      },
      builder: (context, state) {
        final isSubmitting = state.status == ProductStatus.submitting;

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
                  // Encabezado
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
                              ? Icons.edit_note_rounded
                              : Icons.inventory_2_outlined,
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
                              _isEditing ? 'Editar producto' : 'Nuevo producto',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _isEditing
                                  ? 'Producto #${widget.initialProduct!.identificationNumber}'
                                  : 'Configura unidad de venta y precio sugerido',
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

                  // Campo 1: Nombre del producto
                  TextFormField(
                    controller: _nameController,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del producto *',
                      hintText: 'Ej. Cemento Gris 50 kg',
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                    ),
                    validator: _validateName,
                  ),
                  const SizedBox(height: 16),

                  // Campo 2: Selector segmentado de SaleMethod (Unidad, Peso, Metro)
                  const Text(
                    'Método de venta *',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<SaleMethod>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<SaleMethod>(
                        value: SaleMethod.Unidad,
                        icon: Icon(Icons.widgets_outlined, size: 18),
                        label: Text('Unidad'),
                      ),
                      ButtonSegment<SaleMethod>(
                        value: SaleMethod.Peso,
                        icon: Icon(Icons.scale_outlined, size: 18),
                        label: Text('Peso'),
                      ),
                      ButtonSegment<SaleMethod>(
                        value: SaleMethod.Metro,
                        icon: Icon(Icons.straighten_rounded, size: 18),
                        label: Text('Metro'),
                      ),
                    ],
                    selected: {_selectedSaleMethod},
                    onSelectionChanged: isSubmitting
                        ? null
                        : (selection) {
                            setState(() {
                              _selectedSaleMethod = selection.first;
                            });
                          },
                  ),
                  const SizedBox(height: 16),

                  // Campo condicional: Peso referencial (kg) solo si saleMethod == SaleMethod.Peso
                  if (_isPeso) ...[
                    TextFormField(
                      controller: _weightController,
                      enabled: !isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Peso referencial (kg) *',
                        hintText: 'Ej. 1.0',
                        suffixText: 'kg',
                        prefixIcon: Icon(Icons.scale_outlined),
                      ),
                      validator: _validateWeight,
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Campo 3: Precio sugerido ($)
                  TextFormField(
                    controller: _priceController,
                    enabled: !isSubmitting,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(
                      fontFeatures: AppTextStyles.tabularFigures,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Precio sugerido *',
                      hintText: '0.00',
                      prefixText: '\$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: _validatePrice,
                  ),
                  const SizedBox(height: 14),

                  // Campo 4: Descripción opcional
                  TextFormField(
                    controller: _descriptionController,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLines: 2,
                    minLines: 1,
                    maxLength: _maxDescriptionLength,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: const InputDecoration(
                      labelText: 'Descripción (opcional)',
                      hintText: 'Detalles adicionales, marca o presentación',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                    validator: _validateDescription,
                  ),

                  if (_inlineErrorMessage != null) ...[
                    const SizedBox(height: 8),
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

                  const SizedBox(height: 16),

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
                                  : 'Guardar producto',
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
