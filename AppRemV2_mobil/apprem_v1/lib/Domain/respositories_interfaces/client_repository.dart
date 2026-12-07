
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';

abstract class ClientRepository {

Future<Result<List<Client>>> getClients();
  Future<Result<void>> saveClient(Client client);
  Future<Result<void>> updateClient(Client client);
  Future<Result<void>> deleteClient(Client client);
  Future<Result<int>> getNextIdentificationNumber();
}