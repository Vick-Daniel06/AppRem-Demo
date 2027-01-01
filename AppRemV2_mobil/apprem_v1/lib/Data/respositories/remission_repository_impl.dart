
import 'package:apprem_v1/Data/datasources/remission_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/detail_line_mapper.dart';
import 'package:apprem_v1/Data/mappers/remission_mapper.dart';
import 'package:apprem_v1/Data/security/integrity_signer.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart' as domain;
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';
import 'dart:developer' as developer;

class RemissionRepositoryImpl implements RemissionRepository {
  final RemissionLocalDataSource _localDataSource;
  final IntegritySigner _integritySigner;

  RemissionRepositoryImpl(this._localDataSource, this._integritySigner);

  @override
  Future<Result<void>> saveRemission(domain.Remission remission) async{
    try{
      final remissionSig = await _integritySigner.signRemission(
        id: remission.id,
        folio: remission.folio,
        creationDate: remission.creationDate,
        companyNameSnapshot: remission.companyNameSnapshot,
        clientNameSnapshot: remission.clientNameSnapshot,
        totalAmount: remission.totalAmount,
      );
      final remissionCompanion = RemissionMapper.toCompanion(remission, hmacSignatureOverride: remissionSig);

      final detailCompanions = await Future.wait(
        remission.details.map((line) async {
          final lineSig = await _integritySigner.signDetailLine(
            id: line.id,
            remissionId: line.remissionId,
            productId: line.productId,
            productNameSnapshot: line.productNameSnapshot,
            amount: line.amount,
            unitPriceAtThatTime: line.unitPriceAtThatTime,
            subTotal: line.subTotal,
          );
          return DetailLineMapper.toCompanion(
            line,
            hmacSignatureOverride: lineSig,
          );
        }),
      );
      await _localDataSource.saveOrUpdateRemission(remissionCompanion, detailCompanions);

      return const Success(null);
    }catch(e){
      return Failure('Error al guardar la remision localmente: $e');
    }
  }

  @override
  Future<Result<List<domain.Remission>>>getRemissionsHistory({int limit = 20, int offset = 0}) async{
    try{
      final rows = await _localDataSource.getPaginatedHistory(limit: limit, offset: offset);
      final remissions = await Future.wait(rows.map(_mapAndVerifyRow));

      return Success(remissions);
    }catch(e){
      return Failure('Error al cargar el historial de remsiones: $e');
    }
  }

  @override
  Future<Result<domain.Remission?>>getRemissionById(String id) async{
    try{
      final row = await _localDataSource.getRemissionById(id);
      if(row == null) return const Success(null);

      final remission = await _mapAndVerifyRow(row);
      return Success(remission);
    }catch(e){
      return Failure('Error al consultar la remision: $e');
    }
  }

  @override
  Future<Result<int>>getNextFolio() async{
    try{
      final nextFolio = await _localDataSource.getTheNextFolio();
      return Success(nextFolio);
    }catch(e){
      return Failure('Error al generar el siguiente folio: $e');
    }
  }
  @override
  Future<Result<List<domain.Remission>>> searchRemissions({
    required String query,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final rows = await _localDataSource.searchRemissions(
        query: query,
        limit: limit,
        offset: offset,
      );

      final remissions = await Future.wait(rows.map(_mapAndVerifyRow));

      return Success(remissions);
    } catch (e) {
      return Failure('Error al buscar remisiones: $e');
    }
  }

//HELPER to mapper row and validate
  Future<domain.Remission> _mapAndVerifyRow(RemissionWithDetailsRow row) async {
    final entity = RemissionMapper.toEntity(row.remission, row.details);

    final headerValid = await _integritySigner.verifyRemission(
      storedSignature: row.remission.hmacSignature,
      id: row.remission.id,
      folio: row.remission.folio,
      creationDate: row.remission.creationDate,
      companyNameSnapshot: row.remission.companyNameSnapshot,
      clientNameSnapshot: row.remission.clientNameSnapshot,
      totalAmount: row.remission.totalAmount,
    );

    final totalsMatch =
        row.remission.totalAmount.toStringAsFixed(2) ==
        entity.totalAmount.toStringAsFixed(2);

    var linesValid = true;
    for (final line in row.details) {
      final isLineOk = await _integritySigner.verifyDetailLine(
        storedSignature: line.hmacSignature,
        id: line.id,
        remissionId: line.remissionId,
        productId: line.productId,
        productNameSnapshot: line.productNameSnapshot,
        amount: line.amount,
        unitPriceAtThatTime: line.unitPriceAtThatTime,
        subTotal: line.subTotal,
      );
      if (!isLineOk) {
        linesValid = false;
        break;
      }
    }

    final isValid = headerValid && totalsMatch && linesValid;
    if (!isValid) {
      developer.log(
        'Inconsistencia HMAC detectada en remisión #${row.remission.folio} (id: ${row.remission.id})',
        name: 'AppRem.Integrity',
      );
    }

    return entity.withIntegrityStatus(isValid);
  }
}