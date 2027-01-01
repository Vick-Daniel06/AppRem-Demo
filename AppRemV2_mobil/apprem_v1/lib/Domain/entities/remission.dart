import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart';
import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';

class Remission extends Equatable {
  final String id;
  final String clientId;
  final String accountId;
  final String folio;
  final DateTime creationDate;
  final String companyNameSnapshot;
  final String clientNameSnapshot;
  final double totalAmount;
  final String? clientSignaturePath;
  final String? userSignaturePath;
  final String? companyPhotoPath;
  final String? fotoEvidenciaPath;
  final DateTime updatedAt;
  final bool isSynced;
  final List<DetailLine> details;
    //IMPORTANTEL: falta implementar la creacion de firma HMAC
  final String hmacSignature; //Signature HMAC
  final bool isIntegrityValid;

  const Remission._({
    required this.id,
    required this.clientId,
    required this.accountId,
    required this.folio,
    required this.creationDate,
    required this.companyNameSnapshot,
    required this.clientNameSnapshot,
    required this.totalAmount,
    this.clientSignaturePath,
    this.userSignaturePath,
    this.companyPhotoPath,
    this.fotoEvidenciaPath,
    required this.updatedAt,
    required this.isSynced,
    required this.details,
    required this.hmacSignature,
    this.isIntegrityValid = true,
  });
//Factory Method Rich
  static Result<Remission> create({
    String? id,
    required String clientId,
    required String accountId,
    required String folio,
    DateTime? creationDate,
    required String companyNameSnapshot,
    required String clientNameSnapshot,
    String? clientSignaturePath,
    String? userSignaturePath,
    String? companyPhotoPath,
    String? fotoEvidenciaPath,
    DateTime? updatedAt,
    bool isSynced = false,
    required List<DetailLine> details,
    String hmacSignature = '',
    bool isIntegrityValid = true
  }) {
final effectiveId = id ?? const Uuid().v7();

    if (folio.trim().isEmpty) {
      return const Failure('El folio es obligatorio.');
    }
    if (companyNameSnapshot.trim().isEmpty) {
      return const Failure('El nombre del negocio es obligatorio.');
    }
    if (clientNameSnapshot.trim().isEmpty) {
      return const Failure('El nombre del cliente es obligatorio.');
    }


    if (details.isEmpty) {
      return const Failure('La remisión debe tener al menos un detalle.');
    }

    double calculatedTotal = 0;
    for (final detail in details) {
      if (detail.remissionId != effectiveId) {
        return const Failure(
          'Una línea de detalle no corresponde al identificador de esta remisión.',
        );
      }
      if (detail.accountId != accountId) {
        return const Failure(
          'Una línea de detalle no pertenece a la misma cuenta.',
        );
      }
      calculatedTotal += detail.subTotal;
    }
    calculatedTotal = (calculatedTotal * 100).roundToDouble() / 100;

    final nowUtc = DateTime.now().toUtc();

    return Success(Remission._(
      id: id ?? const Uuid().v7(),
      clientId: clientId,
      accountId: accountId,
      folio: folio,
      creationDate: creationDate ?? nowUtc,
      companyNameSnapshot: companyNameSnapshot,
      clientNameSnapshot: clientNameSnapshot,
      totalAmount: calculatedTotal,
      clientSignaturePath: clientSignaturePath,
      userSignaturePath: userSignaturePath,
      companyPhotoPath: companyPhotoPath,
      fotoEvidenciaPath: fotoEvidenciaPath,
      updatedAt: updatedAt ?? nowUtc,
      isSynced: isSynced,
      details: List.unmodifiable(details), // unmodifiable protected against external modifications
      hmacSignature: hmacSignature,
      isIntegrityValid: isIntegrityValid,
    ));
  }


  @override
  List<Object?> get props => [id, clientId, accountId, folio, creationDate, companyNameSnapshot, clientNameSnapshot, totalAmount, clientSignaturePath, userSignaturePath, companyPhotoPath, fotoEvidenciaPath, updatedAt, isSynced, details, hmacSignature, isIntegrityValid];
    
  //HELPER
  Remission withIntegrityStatus(bool isValid) {
    if (isIntegrityValid == isValid) return this;
    return Remission._(
      id: id,
      clientId: clientId,
      accountId: accountId,
      folio: folio,
      creationDate: creationDate,
      companyNameSnapshot: companyNameSnapshot,
      clientNameSnapshot: clientNameSnapshot,
      totalAmount: totalAmount,
      clientSignaturePath: clientSignaturePath,
      userSignaturePath: userSignaturePath,
      companyPhotoPath: companyPhotoPath,
      fotoEvidenciaPath: fotoEvidenciaPath,
      updatedAt: updatedAt,
      isSynced: isSynced,
      details: details,
      hmacSignature: hmacSignature,
      isIntegrityValid: isValid,
    );
  }
}