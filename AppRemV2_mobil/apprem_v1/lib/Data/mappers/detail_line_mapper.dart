
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart' as domain;
import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:drift/drift.dart';

class DetailLineMapper{

  //Drift to Domain entity
  static domain.DetailLine toEntity(db.DetailLine driftLine){
    final result = domain.DetailLine.create(
      id: driftLine.id,
      remissionId: driftLine.remissionId,
      productId: driftLine.productId,
      accountId: driftLine.accountId,
      productNameSnapshot: driftLine.productNameSnapshot,
      amount: driftLine.amount,
      originalSuggestedPrice: driftLine.originalSuggestedPrice,
      unitPriceAtThatTime: driftLine.unitPriceAtThatTime,
      description: driftLine.description,
      isSynced: driftLine.isSynced,
      hmacSignature: driftLine.hmacSignature,
    );
    return switch(result){
      Success(value: final detailLine) => detailLine,
      Failure(errorMessage: final msg) => 
      throw FormatException('Error de integridad en la tabla DetailLine: $msg'),
    };
  }
  //Domain entity to Drift companion
  static db.DetailLinesCompanion toCompanion(domain.DetailLine entity, {String? hmacSignatureOverride}){
    return db.DetailLinesCompanion(
      id: Value(entity.id),
      remissionId: Value(entity.remissionId),
      productId: Value(entity.productId),
      accountId: Value(entity.accountId),
      productNameSnapshot: Value(entity.productNameSnapshot),
      amount: Value(entity.amount),
      originalSuggestedPrice: Value(entity.originalSuggestedPrice),
      unitPriceAtThatTime: Value(entity.unitPriceAtThatTime),
      subTotal: Value(entity.subTotal),
      description: Value(entity.description),
      isSynced: Value(entity.isSynced),
      hmacSignature: Value(hmacSignatureOverride ?? entity.hmacSignature),
    );
  }
}