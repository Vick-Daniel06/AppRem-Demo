import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';

class DeleteClientUsecase {
  final ClientRepository _repository;

  DeleteClientUsecase(this._repository);

  Future<Result<void>> call(Client client) async {
    if (client.deletedAt != null) {
      return const Failure('Este cliente ya se encuentra eliminado.');
    }

    return await _repository.deleteClient(client);
  }
}