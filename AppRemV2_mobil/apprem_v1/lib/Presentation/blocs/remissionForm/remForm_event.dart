
import 'package:apprem_v1/Domain/entities/account.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/entities/product.dart';
import 'package:equatable/equatable.dart';

abstract class RemformEvent extends Equatable {
  const RemformEvent();
  @override
  List<Object?> get props => [];
}
final class InitializeRemissionFormEvent extends RemformEvent {
  const InitializeRemissionFormEvent();
}
final class RefreshFormCatalogsEvent extends RemformEvent {
  final Client? autoSelectClient;

  const RefreshFormCatalogsEvent({this.autoSelectClient});

  @override
  List<Object?> get props => [autoSelectClient];
}
final class SelectClientEvent extends RemformEvent {
  final Client? client;

  const SelectClientEvent(this.client);

  @override
  List<Object?> get props => [client];
}
final class AddRemissionLineEvent extends RemformEvent {
  final Product product;
  final double amount;
  final double unitPriceAtThatTime;
  final String? description;

  const AddRemissionLineEvent({
    required this.product,
    required this.amount,
    required this.unitPriceAtThatTime,
    this.description,
  });

  @override
  List<Object?> get props => [product, amount, unitPriceAtThatTime, description];
}
final class UpdateRemissionLineEvent extends RemformEvent {
  final String draftId;
  final double amount;
  final double unitPriceAtThatTime;
  final String? description;
  final bool clearDescription;

  const UpdateRemissionLineEvent({
    required this.draftId,
    required this.amount,
    required this.unitPriceAtThatTime,
    this.description,
    this.clearDescription = false,
  });

  @override
  List<Object?> get props => [
        draftId,
        amount,
        unitPriceAtThatTime,
        description,
        clearDescription,
      ];
}
final class RemoveRemissionLineEvent extends RemformEvent {
  final String draftId;

  const RemoveRemissionLineEvent(this.draftId);

  @override
  List<Object?> get props => [draftId];
}
final class SubmitRemissionEvent extends RemformEvent {
  final Account account;
  final String? clientSignaturePath;
  final String? userSignaturePath;
  final String? fotoEvidenciaPath;
  final String? companyNameOverride;

  const SubmitRemissionEvent({
    required this.account,
    required this.clientSignaturePath,
    required this.userSignaturePath,
    this.fotoEvidenciaPath,
    this.companyNameOverride,
  });

  @override
  List<Object?> get props => [
        account,
        clientSignaturePath,
        userSignaturePath,
        fotoEvidenciaPath,
        companyNameOverride,
      ];
}
final class ResetRemissionFormEvent extends RemformEvent {
  const ResetRemissionFormEvent();
}