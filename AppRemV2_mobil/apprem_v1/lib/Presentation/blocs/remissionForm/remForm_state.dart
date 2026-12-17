
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/usecases/remission/create_remission_use_case.dart';
import 'package:equatable/equatable.dart';

enum RemissionFormStatus {
  initial,
  loading,
  ready,
  submitting,
  submitted,
  error,
}

class RemissionLineDraft extends Equatable {
  final String draftId;
  final Product product;
  final double amount;
  final double unitPriceAtThatTime;
  final String? description;

  const RemissionLineDraft({
    required this.draftId,
    required this.product,
    required this.amount,
    required this.unitPriceAtThatTime,
    this.description,
  });

  double get subTotal =>
      ((amount * unitPriceAtThatTime) * 100).roundToDouble() / 100;

  RemissionLineInput toInput() => RemissionLineInput(
        product: product,
        amount: amount,
        unitPriceAtThatTime: unitPriceAtThatTime,
        description: description,
      );

  RemissionLineDraft copyWith({
    Product? product,
    double? amount,
    double? unitPriceAtThatTime,
    String? description,
    bool clearDescription = false,
  }) {
    return RemissionLineDraft(
      draftId: draftId,
      product: product ?? this.product,
      amount: amount ?? this.amount,
      unitPriceAtThatTime: unitPriceAtThatTime ?? this.unitPriceAtThatTime,
      description: clearDescription ? null : (description ?? this.description),
    );
  }

  @override
  List<Object?> get props => [
        draftId,
        product,
        amount,
        unitPriceAtThatTime,
        description,
      ];
}

class RemformState extends Equatable {
  final RemissionFormStatus status;
  final String nextFolio;
  final List<Client> availableClients;
  final List<Product> availableProducts;
  final Client? selectedClient;
  final List<RemissionLineDraft> lines;
  final Remission? createdRemission;
  final String? errorMessage;
  final String? successMessage;

  const RemformState({
    this.status = RemissionFormStatus.initial,
    this.nextFolio = '0001',
    this.availableClients = const [],
    this.availableProducts = const [],
    this.selectedClient,
    this.lines = const [],
    this.createdRemission,
    this.errorMessage,
    this.successMessage,
  });

  bool get isLoading => status == RemissionFormStatus.loading;

  bool get isSubmitting => status == RemissionFormStatus.submitting;

  bool get hasClients => availableClients.isNotEmpty;

  bool get hasProducts => availableProducts.isNotEmpty;

  bool get hasLines => lines.isNotEmpty;

  double get totalAmount {
    final raw = lines.fold<double>(0, (sum, item) => sum + item.subTotal);
    return (raw * 100).roundToDouble() / 100;
  }

  /// Campos transitorios (createdRemission, errorMessage, successMessage)
  /// se limpian por defecto en cada nueva emisión.
  RemformState copyWith({
    RemissionFormStatus? status,
    String? nextFolio,
    List<Client>? availableClients,
    List<Product>? availableProducts,
    Client? selectedClient,
    bool clearSelectedClient = false,
    List<RemissionLineDraft>? lines,
    Remission? createdRemission,
    String? errorMessage,
    String? successMessage,
  }) {
    return RemformState(
      status: status ?? this.status,
      nextFolio: nextFolio ?? this.nextFolio,
      availableClients: availableClients ?? this.availableClients,
      availableProducts: availableProducts ?? this.availableProducts,
      selectedClient: clearSelectedClient
          ? null
          : (selectedClient ?? this.selectedClient),
      lines: lines ?? this.lines,
      createdRemission: createdRemission,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        nextFolio,
        availableClients,
        availableProducts,
        selectedClient,
        lines,
        createdRemission,
        errorMessage,
        successMessage,
      ];
}