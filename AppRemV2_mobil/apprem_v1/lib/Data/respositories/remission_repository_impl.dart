
import 'package:apprem_v1/Data/datasources/remission_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/detail_line_mapper.dart';
import 'package:apprem_v1/Data/mappers/remission_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart' as domain;
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';

class RemissionRepositoryImpl implements RemissionRepository {
  final RemissionLocalDataSource _localDataSource;

  RemissionRepositoryImpl({required RemissionLocalDataSource localDataSource}) : _localDataSource = localDataSource;

  @override
  Future<Result<void>> saveRemission(domain.Remission remission) async{
    try{
      final remissionCompanion = RemissionMapper.toCompanion(remission);
      final detailsCompanion = remission.details.map((line) => DetailLineMapper.toCompanion(line)).toList();
      await _localDataSource.saveOrUpdateRemission(remissionCompanion, detailsCompanion);

      return const Success(null);
    }catch(e){
      return Failure('Error al guardar la remision localmente: $e');
    }
  }

  @override
  Future<Result<List<domain.Remission>>>getRemissionsHistory({int limit = 20, int offset = 0}) async{
    try{
      final rows = await _localDataSource.getPaginatedHistory(limit: limit, offset: offset);
      final remissions = rows.map((row) => RemissionMapper.toEntity(row.remission, row.details)).toList();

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

      final remission = RemissionMapper.toEntity(row.remission, row.details);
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

      final remissions = rows
          .map((row) => RemissionMapper.toEntity(row.remission, row.details))
          .toList();

      return Success(remissions);
    } catch (e) {
      return Failure('Error al buscar remisiones: $e');
    }
  }

}