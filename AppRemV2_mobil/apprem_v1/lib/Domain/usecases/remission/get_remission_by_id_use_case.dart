
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/remission_repository.dart';

class GetRemissionByIdUseCase {
  final RemissionRepository _repository;
  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  GetRemissionByIdUseCase(this._repository);

Future<Result<Remission>> call(String remissionId) async {
    final cleanId = remissionId.trim();

    if (!_uuidRegex.hasMatch(cleanId) || cleanId == _emptyGuid) {
      return const Failure('El identificador de la remisión no es válido.');
    }

    final result = await _repository.getRemissionById(cleanId);
    if (result is Failure<Remission?>) {
      return Failure(result.errorMessage);
    }

    final remission = (result as Success<Remission?>).value;
    if (remission == null) {
      return const Failure('No se encontró la remisión solicitada.');
    }

    return Success(remission);
  }
}