import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';

class UpdateClientUsecase {
  final ClientRepository _repository;
  static const int _minLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxLocationLength = 200;

  UpdateClientUsecase(this._repository);

  Future<Result<Client>> call({
    required Client currentClient,
    String? clientName,
    String? locationClient,
  }) async {
    if (currentClient.deletedAt != null) {
      return const Failure('No se puede editar un cliente que ya fue eliminado.');
    }

    String? cleanName;
    if (clientName != null) {
      final normalized = clientName.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.isEmpty) {
        return const Failure('El nombre del cliente es obligatorio.');
      }
      if (normalized.length < _minLength) {
        return const Failure(
          'El nombre del cliente debe tener al menos 2 caracteres.',
        );
      }
      if (normalized.length > _maxNameLength) {
        return const Failure(
          'El nombre del cliente no puede exceder los 100 caracteres.',
        );
      }
      cleanName = normalized;
    }

    String? cleanLocation;
    if (locationClient != null) {
      final normalized = locationClient.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (normalized.isEmpty) {
        return const Failure('La ubicación del cliente es obligatoria.');
      }
      if (normalized.length < _minLength) {
        return const Failure(
          'La ubicación del cliente debe tener al menos 2 caracteres.',
        );
      }
      if (normalized.length > _maxLocationLength) {
        return const Failure(
          'La ubicación del cliente no puede exceder los 200 caracteres.',
        );
      }
      cleanLocation = normalized;
    }

    final effectiveName = cleanName ?? currentClient.clientName;
    final effectiveLocation = cleanLocation ?? currentClient.locationClient;

    if (currentClient.clientName == effectiveName &&
        currentClient.locationClient == effectiveLocation) {
      return Success(currentClient);
    }

    final updateResult = currentClient.updateInfo(
      clientName: effectiveName,
      locationClient: effectiveLocation,
    );

    if (updateResult is Failure<Client>) {
      return Failure(updateResult.errorMessage);
    }

    final updatedClient = (updateResult as Success<Client>).value;

    final saveResult = await _repository.updateClient(updatedClient);
    return switch (saveResult) {
      Success() => Success(updatedClient),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}