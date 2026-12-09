import 'package:apprem_v1/Domain/core/result.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class DetailLine extends Equatable {
  final String id;
  final String remissionId;
  final String productId;
  final String accountId;
  final String productNameSnapshot;
  final double amount;
  final double originalSuggestedPrice;
  final double unitPriceAtThatTime;
  final double subTotal;
  final String? description;
  final bool isSynced;
  //IMPORTANTEL: falta implementar la creacion de firma HMAC
  final String hmacSignature;

  const DetailLine._({
    required this.id,
    required this.remissionId,
    required this.productId,
    required this.accountId,
    required this.productNameSnapshot,
    required this.amount,
    required this.originalSuggestedPrice,
    required this.unitPriceAtThatTime,
    required this.subTotal,
    this.description,
    required this.isSynced,
    required this.hmacSignature
  });
//Factory Method Rich
  static Result<DetailLine> create({
    String? id,
    required String remissionId,
    required String productId,
    required String accountId,
    required String productNameSnapshot,
    required double amount,
    required double originalSuggestedPrice,
    required double unitPriceAtThatTime,
    String? description,
    bool isSynced = false,
    String hmacSignature = ''
  }) {
    if (productNameSnapshot.trim().isEmpty) {
      return const Failure('El nombre del producto en el detalle es obligatorio.');
    }
    if (!amount.isFinite || amount <= 0) {
      return const Failure('La cantidad debe ser mayor a cero.');
    }
    if (!originalSuggestedPrice.isFinite || originalSuggestedPrice < 0) {
      return const Failure('El precio sugerido original no puede ser negativo.');
    }
    if (!unitPriceAtThatTime.isFinite || unitPriceAtThatTime < 0) {
      return const Failure('El precio unitario no puede ser negativo.');
    }
    //Round to 2 decimal places
    final subTotal = ((amount * unitPriceAtThatTime) * 100).roundToDouble() / 100;

    return Success(DetailLine._(
      id: id ?? const Uuid().v7(),
      remissionId: remissionId,
      productId: productId,
      accountId: accountId,
      productNameSnapshot: productNameSnapshot,
      amount: amount,
      originalSuggestedPrice: originalSuggestedPrice,
      unitPriceAtThatTime: unitPriceAtThatTime,
      subTotal: subTotal,
      description: description,
      isSynced: isSynced,
      hmacSignature: hmacSignature
    ));
  }

  @override
  List<Object?> get props => [id, remissionId, productId, accountId, productNameSnapshot, amount, originalSuggestedPrice, unitPriceAtThatTime, subTotal, description, isSynced, hmacSignature];
}