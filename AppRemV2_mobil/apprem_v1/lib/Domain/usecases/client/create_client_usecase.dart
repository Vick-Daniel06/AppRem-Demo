import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';

class CreateClientUsecase {
  final ClientRepository _repository;
  static const int _minLength = 2;
  static const int _maxNameLength = 100;
  static const int _maxLocationLength = 200;
  static const String _emptyGuid = '00000000-0000-0000-0000-000000000000';
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  CreateClientUsecase(this._repository);

  Future<Result<Client>> call({
    required String accountId,
    required String clientName,
    required String locationClient,
  }) async {
    final cleanAccountId = accountId.trim();
    if (!_uuidRegex.hasMatch(cleanAccountId) || cleanAccountId == _emptyGuid) {
      return const Failure(
        'No hay una cuenta local válida asociada para crear el cliente.',
      );
    }

    final cleanName = clientName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanName.isEmpty) {
      return const Failure('El nombre del cliente es obligatorio.');
    }
    if (cleanName.length < _minLength) {
      return const Failure(
        'El nombre del cliente debe tener al menos 2 caracteres.',
      );
    }
    if (cleanName.length > _maxNameLength) {
      return const Failure(
        'El nombre del cliente no puede exceder los 100 caracteres.',
      );
    }

    final cleanLocation = locationClient.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanLocation.isEmpty) {
      return const Failure('La ubicación del cliente es obligatoria.');
    }
    if (cleanLocation.length < _minLength) {
      return const Failure(
        'La ubicación del cliente debe tener al menos 2 caracteres.',
      );
    }
    if (cleanLocation.length > _maxLocationLength) {
      return const Failure(
        'La ubicación del cliente no puede exceder los 200 caracteres.',
      );
    }

    final nextNumberResult = await _repository.getNextIdentificationNumber();
    if (nextNumberResult is Failure<int>) {
      return Failure(nextNumberResult.errorMessage);
    }
    final nextNumber = (nextNumberResult as Success<int>).value;

    final createResult = Client.create(
      accountId: cleanAccountId,
      identificationNumber: nextNumber,
      clientName: cleanName,
      locationClient: cleanLocation,
      isSynced: false,
    );

    if (createResult is Failure<Client>) {
      return Failure(createResult.errorMessage);
    }

    final newClient = (createResult as Success<Client>).value;

    final saveResult = await _repository.saveClient(newClient);
    return switch (saveResult) {
      Success() => Success(newClient),
      Failure(errorMessage: final msg) => Failure(msg),
    };
  }
}