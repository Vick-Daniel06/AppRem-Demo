
import 'package:apprem_v1/Data/datasources/client_local_data_source.dart';
import 'package:apprem_v1/Data/mappers/client_mapper.dart';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart' as domain;
import 'package:apprem_v1/Domain/respositories_interfaces/client_repository.dart';

class ClientRepositoryImpl implements ClientRepository {
  final ClientLocalDataSource _localDataSource;

  ClientRepositoryImpl({required ClientLocalDataSource localDataSource})
  :_localDataSource = localDataSource;

  @override
  Future<Result<List<domain.Client>>>getClients() async{
    try{
      final driftClients = await _localDataSource.getClients();
      final domainClients = driftClients.map((c) => ClientMapper.toEntity(c)).toList();
      return Success(domainClients);
    }catch(e){
      return Failure('Error al cargar el catálogo de clientes: $e');
    }
  }
  @override
  Future<Result<void>>saveClient(domain.Client client) async{
    try{
      final companion = ClientMapper.toCompanion(client);
      await _localDataSource.saveOrUpdateClients(companion);
      return const Success(null);
    }catch(e){
      return Failure('Error al guardar el cliente localmente: $e');
    }
  }

  @override
  Future<Result<void>>updateClient(domain.Client client) async{
    return await saveClient(client);  
  }
  @override
  Future<Result<void>>deleteClient(domain.Client client) async{
    try{
      //Soft Delete
      final deleteResult = client.markAsDeleted();
      return switch(deleteResult){
        Success(value: final deletedClient) => await saveClient(deletedClient),
        Failure(errorMessage: final msg) => Failure(msg)
      };
    }catch(e){
      return Failure('Error al eliminar el cliente: $e');
    }
  }

  @override
  Future<Result<int>>getNextIdentificationNumber() async{
    try{
      final nextNumber = await _localDataSource.getTheNextIdentificationNumber();
      return Success(nextNumber);
    }catch(e){
      return Failure('Error al calcular el número del cliente: $e');
    }
  }

}