
import 'dart:math';

import 'package:apprem_v1/Data/mappers/detail_line_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart' as domain;
import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

class RemissionMapper{

//Drift(header and lines) to domain entity
  static domain.Remission toEntity(db.Remission driftRemission, List<db.DetailLine> driftLines){
    final domainDetails = driftLines.map((line) => DetailLineMapper.toEntity(line)).toList();

    final result = domain.Remission.create(
      id: driftRemission.id,
      clientId: driftRemission.clientId,
      accountId: driftRemission.accountId,
      folio: driftRemission.folio,
      creationDate: driftRemission.creationDate,
      companyNameSnapshot: driftRemission.companyNameSnapshot,
      clientNameSnapshot: driftRemission.clientNameSnapshot,
      clientSignaturePath: driftRemission.clientSignaturePath,
      userSignaturePath: driftRemission.userSignaturePath,
      companyPhotoPath: driftRemission.companyPhotoPath,
      fotoEvidenciaPath: driftRemission.fotoEvidenciaPath,
      updatedAt: driftRemission.updatedAt,
      isSynced: driftRemission.isSynced,
      details: domainDetails,
      hmacSignature: driftRemission.hmacSignature,

    );
    return switch(result) {
      Success(value: final remission) => remission,
      Failure(errorMessage: final msg) =>
      throw FormatException('Error de integridad en la tabla Remissions: $msg')
    };
  }

  static db.RemissionsCompanion toCompanion(domain.Remission entity, {String? hmacSignatureOverride}){
    return db.RemissionsCompanion(
      id: Value(entity.id),
      clientId: Value(entity.clientId),
      accountId: Value(entity.accountId),
      folio: Value(entity.folio),
      creationDate: Value(entity.creationDate),
      companyNameSnapshot: Value(entity.companyNameSnapshot),
      clientNameSnapshot: Value(entity.clientNameSnapshot),
      totalAmount: Value(entity.totalAmount),
      clientSignaturePath: Value(entity.clientSignaturePath),
      userSignaturePath: Value(entity.userSignaturePath),
      companyPhotoPath: Value(entity.companyPhotoPath),
      fotoEvidenciaPath: Value(entity.fotoEvidenciaPath),
      updatedAt: Value(entity.updatedAt),
      isSynced: Value(entity.isSynced),
      hmacSignature: Value(hmacSignatureOverride ?? entity.hmacSignature),
    );
  }

}