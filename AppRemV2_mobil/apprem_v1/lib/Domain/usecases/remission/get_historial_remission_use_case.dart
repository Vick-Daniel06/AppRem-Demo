
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';

class GetHistorialRemissionUseCase {
  final RemissionRepository _repository;
  static const int _maxPageSize = 100;
  GetHistorialRemissionUseCase(this._repository);

  Future<Result<List<Remission>>> call({
    int limit = 20,
    int offset = 0,
  }) async {
    if (limit <= 0 || limit > _maxPageSize) {
      return const Failure(
        'El tamaño de página debe estar entre 1 y 100 registros.',
      );
    }
    if (offset < 0) {
      return const Failure('El desplazamiento de paginación no puede ser negativo.');
    }

    return await _repository.getRemissionsHistory(
      limit: limit,
      offset: offset,
    );
  }
}