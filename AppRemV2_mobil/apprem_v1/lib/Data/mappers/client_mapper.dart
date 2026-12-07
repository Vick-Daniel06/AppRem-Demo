import 'package:apprem_v1/Data/database/app_database.dart' as db;
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart' as domain;
import 'package:drift/drift.dart';


class ClientMapper{

  //Drift to Domain(Dart)
  static domain.Client toEntity(db.Client driftClient){
    final result = domain.Client.create(
      id: driftClient.id,
      accountId: driftClient.accountId,
      identificationNumber: driftClient.identificationNumber,
      clientName: driftClient.clientName,
      locationClient: driftClient.locationClient,
      updatedAt: driftClient.updatedAt,
      deletedAt: driftClient.deletedAt,
      isSynced: driftClient.isSynced,
      );
      return switch (result) {
      Success(value: final client) => client,
      Failure(errorMessage: final msg) =>
        throw FormatException('Error de integridad en tabla Clients: $msg'),
    };
    /*if (result is Success<domain.Client>) {
      return result.value;
    } else {
      throw FormatException('Error de integridad en BD: ${(result as Failure).errorMessage}');
    }*/
  }

    //Domain entity to Drift
    static db.ClientsCompanion toCompanion(domain.Client entity){
        return db.ClientsCompanion(
          id: Value(entity.id),
      accountId: Value(entity.accountId),
      identificationNumber: Value(entity.identificationNumber),
      clientName: Value(entity.clientName),
      locationClient: Value(entity.locationClient),
      updatedAt: Value(entity.updatedAt),
      deletedAt: Value(entity.deletedAt),
      isSynced: Value(entity.isSynced),
        );
    } 
  }


