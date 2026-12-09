import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';

class GetClientsUsecase {
  final ClientRepository _repository;
  GetClientsUsecase(this._repository);

  Future<Result<List<Client>>> call({String? query}) async {
    final result = await _repository.getClients();
    if (result is Failure<List<Client>>) {
      return Failure(result.errorMessage);
    }

    final clients = (result as Success<List<Client>>).value;
    final cleanQuery = query?.trim().toLowerCase() ?? '';

    if (cleanQuery.isEmpty) {
      return Success(clients);
    }

    final filtered = clients.where((c) {
      final matchesName = c.clientName.toLowerCase().contains(cleanQuery);
      final matchesLocation =
          c.locationClient.toLowerCase().contains(cleanQuery);
      final matchesNumber =
          c.identificationNumber.toString().contains(cleanQuery);
      return matchesName || matchesLocation || matchesNumber;
    }).toList();

    return Success(filtered);
  }
}