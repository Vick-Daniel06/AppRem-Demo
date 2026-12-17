
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/product_repository.dart';
import 'package:apprem_v1/Domain/usecases/client/get_clients_usecase.dart';
import 'package:apprem_v1/Domain/usecases/product/get_products_usecase.dart';
import 'package:apprem_v1/Domain/usecases/remission/create_remission_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_folio_use_case.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_state.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_event.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

class RemformBloc extends Bloc<RemformEvent, RemformState> {
final GetClientsUsecase _getClients;
  final GetProductsUsecase _getProducts;
  final GetFolioUseCase _getNextFolio;
  final CreateRemissionUseCase _createRemission;

  static const int _maxLineDescriptionLength = 250;

  RemformBloc({
    required GetClientsUsecase getClients,
    required GetProductsUsecase getProducts,
    required GetFolioUseCase getNextFolio,
    required CreateRemissionUseCase createRemission,
  })  : _getClients = getClients,
        _getProducts = getProducts,
        _getNextFolio = getNextFolio,
        _createRemission = createRemission,
        super(const RemformState()) {
    on<InitializeRemissionFormEvent>(_onInitialize);
    on<RefreshFormCatalogsEvent>(_onRefreshCatalogs);
    on<SelectClientEvent>(_onSelectClient);
    on<AddRemissionLineEvent>(_onAddLine);
    on<UpdateRemissionLineEvent>(_onUpdateLine);
    on<RemoveRemissionLineEvent>(_onRemoveLine);
    on<SubmitRemissionEvent>(_onSubmit);
    on<ResetRemissionFormEvent>(_onReset);
  }
  Future<void> _onInitialize(
    InitializeRemissionFormEvent event,
    Emitter<RemformState> emit,
  ) async {
    emit(state.copyWith(status: RemissionFormStatus.loading));

    final (clientsResult, productsResult, folioResult) = await (
      _getClients(),
      _getProducts(),
      _getNextFolio(),
    ).wait;

    if (clientsResult is Failure<List<Client>>) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: clientsResult.errorMessage,
      ));
      return;
    }

    if (productsResult is Failure<List<Product>>) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: productsResult.errorMessage,
      ));
      return;
    }

    if (folioResult is Failure<String>) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: folioResult.errorMessage,
      ));
      return;
    }

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      availableClients: (clientsResult as Success<List<Client>>).value,
      availableProducts: (productsResult as Success<List<Product>>).value,
      nextFolio: (folioResult as Success<String>).value,
    ));
  }

  Future<void> _onRefreshCatalogs(
    RefreshFormCatalogsEvent event,
    Emitter<RemformState> emit,
  ) async {
    final (clientsResult, productsResult) = await (
      _getClients(),
      _getProducts(),
    ).wait;

    final clients = switch (clientsResult) {
      Success(value: final list) => list,
      Failure() => state.availableClients,
    };

    final products = switch (productsResult) {
      Success(value: final list) => list,
      Failure() => state.availableProducts,
    };

    // Mantener selección vigente o seleccionar el cliente recién creado desde el modal
    Client? nextSelected = event.autoSelectClient ?? state.selectedClient;
    if (nextSelected != null) {
      final stillExists = clients.any((c) => c.id == nextSelected!.id);
      if (!stillExists) nextSelected = null;
    }

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      availableClients: clients,
      availableProducts: products,
      selectedClient: nextSelected,
      clearSelectedClient: nextSelected == null,
    ));
  }

  void _onSelectClient(
    SelectClientEvent event,
    Emitter<RemformState> emit,
  ) {
    if (event.client != null && event.client!.deletedAt != null) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'No se puede seleccionar un cliente eliminado.',
      ));
      return;
    }

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      selectedClient: event.client,
      clearSelectedClient: event.client == null,
    ));
  }

  void _onAddLine(
    AddRemissionLineEvent event,
    Emitter<RemformState> emit,
  ) {
    if (event.product.deletedAt != null) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'El producto seleccionado fue eliminado.',
      ));
      return;
    }

    final validationError = _validateLineValues(
      amount: event.amount,
      unitPrice: event.unitPriceAtThatTime,
      description: event.description,
    );
    if (validationError != null) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: validationError,
      ));
      return;
    }

    final cleanDesc = _sanitizeDescription(event.description);
    final newDraft = RemissionLineDraft(
      draftId: const Uuid().v7(),
      product: event.product,
      amount: event.amount,
      unitPriceAtThatTime: event.unitPriceAtThatTime,
      description: cleanDesc,
    );

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      lines: [...state.lines, newDraft],
    ));
  }

  void _onUpdateLine(
    UpdateRemissionLineEvent event,
    Emitter<RemformState> emit,
  ) {
    final index = state.lines.indexWhere((l) => l.draftId == event.draftId);
    if (index == -1) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'No se encontró la línea de detalle a actualizar.',
      ));
      return;
    }

    final validationError = _validateLineValues(
      amount: event.amount,
      unitPrice: event.unitPriceAtThatTime,
      description: event.clearDescription ? null : event.description,
    );
    if (validationError != null) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: validationError,
      ));
      return;
    }

    final cleanDesc = event.clearDescription
        ? null
        : _sanitizeDescription(event.description);

    final updatedLines = List<RemissionLineDraft>.from(state.lines);
    updatedLines[index] = updatedLines[index].copyWith(
      amount: event.amount,
      unitPriceAtThatTime: event.unitPriceAtThatTime,
      description: cleanDesc,
      clearDescription: event.clearDescription || cleanDesc == null,
    );

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      lines: updatedLines,
    ));
  }

  void _onRemoveLine(
    RemoveRemissionLineEvent event,
    Emitter<RemformState> emit,
  ) {
    final updatedLines =
        state.lines.where((l) => l.draftId != event.draftId).toList();

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      lines: updatedLines,
    ));
  }

  Future<void> _onSubmit(
    SubmitRemissionEvent event,
    Emitter<RemformState> emit,
  ) async {
    if (state.isSubmitting) return;

    // Validaciones rápidas de UX antes de invocar el Use Case
    final client = state.selectedClient;
    if (client == null) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'Selecciona un cliente antes de guardar la remisión.',
      ));
      return;
    }

    if (state.lines.isEmpty) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'Agrega al menos un producto a la remisión.',
      ));
      return;
    }

    final clientSig = event.clientSignaturePath?.trim() ?? '';
    if (clientSig.isEmpty) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage: 'La firma del cliente es obligatoria.',
      ));
      return;
    }

    final userSig = event.userSignaturePath?.trim() ?? '';
    if (userSig.isEmpty) {
      emit(state.copyWith(
        status: RemissionFormStatus.error,
        errorMessage:
            'La firma del vendedor es obligatoria. Configúrala en tu perfil o fírmala aquí.',
      ));
      return;
    }

    emit(state.copyWith(status: RemissionFormStatus.submitting));

    final result = await _createRemission(
      account: event.account,
      client: client,
      lines: state.lines.map((draft) => draft.toInput()).toList(),
      clientSignaturePath: clientSig,
      userSignaturePath: userSig,
      fotoEvidenciaPath: event.fotoEvidenciaPath,
      companyNameOverride: event.companyNameOverride,
    );

    switch (result) {
      case Success(value: final remission):
        emit(state.copyWith(
          status: RemissionFormStatus.submitted,
          createdRemission: remission,
          successMessage: 'Remisión #${remission.folio} guardada correctamente.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: RemissionFormStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onReset(
    ResetRemissionFormEvent event,
    Emitter<RemformState> emit,
  ) async {
    final folioResult = await _getNextFolio();
    final updatedFolio = switch (folioResult) {
      Success(value: final f) => f,
      Failure() => state.nextFolio,
    };

    emit(state.copyWith(
      status: RemissionFormStatus.ready,
      nextFolio: updatedFolio,
      clearSelectedClient: true,
      lines: const [],
    ));
  }

//HELPERS
  String? _validateLineValues({
    required double amount,
    required double unitPrice,
    String? description,
  }) {
    if (!amount.isFinite || amount <= 0) {
      return 'La cantidad debe ser un número válido mayor a cero.';
    }
    if (!unitPrice.isFinite || unitPrice < 0) {
      return 'El precio unitario debe ser un monto válido mayor o igual a cero.';
    }
    if (description != null &&
        description.trim().length > _maxLineDescriptionLength) {
      return 'La nota del producto no puede exceder los 250 caracteres.';
    }
    return null;
  }

  String? _sanitizeDescription(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}