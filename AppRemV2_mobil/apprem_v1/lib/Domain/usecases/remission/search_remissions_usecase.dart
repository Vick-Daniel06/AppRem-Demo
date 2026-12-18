import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';

class SearchRemissionsUseCase {
  final RemissionRepository _repository;

  static const int _maxPageSize = 100;
  static final RegExp _hashFolioPattern = RegExp(r'^#\d+$');

  SearchRemissionsUseCase(this._repository);

  Future<Result<List<Remission>>> call({
    required String query,
    int limit = 20,
    int offset = 0,
  }) async {
    if (limit <= 0 || limit > _maxPageSize) {
      return const Failure(
        'El tamaño de página debe estar entre 1 y 100 registros.',
      );
    }
    if (offset < 0) {
      return const Failure(
        'El desplazamiento de paginación no puede ser negativo.',
      );
    }

    var cleanQuery = query.trim().replaceAll(RegExp(r'\s+'), ' ');

    if (cleanQuery.isEmpty) {
      return await _repository.getRemissionsHistory(
        limit: limit,
        offset: offset,
      );
    }
    //In the case that the user searh with "#0012", will be 0012 the folio
    if (_hashFolioPattern.hasMatch(cleanQuery)) {
      cleanQuery = cleanQuery.substring(1);
    }

    return await _repository.searchRemissions(
      query: cleanQuery,
      limit: limit,
      offset: offset,
    );
  }
}