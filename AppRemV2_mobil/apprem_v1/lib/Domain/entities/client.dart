import 'package:apprem_v1/Domain/core/result.dart';
import 'package:uuid/uuid.dart';

class Client {
final String id;
  final String accountId;
  final int identificationNumber;
  final String clientName;
  final String locationClient;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final bool isSynced;

  const Client._({
    required this.id,
    required this.accountId,
    required this.identificationNumber,
    required this.clientName,
    required this.locationClient,
    required this.updatedAt,
    this.deletedAt,
    required this.isSynced,
  });

  static Result<Client> create({
    String? id,
    required String accountId,
    int identificationNumber = 0, // Autoincremnetal
    required String clientName,
    required String locationClient,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool isSynced = false,
  }) {
    if (clientName.trim().isEmpty) {
      return const Failure('El nombre del cliente es obligatorio.');
    }
    if (locationClient.trim().isEmpty) {
      return const Failure('La ubicación del cliente es obligatoria.');
    }

    return Success(Client._(
      id: id ?? const Uuid().v7(), 
      accountId: accountId,
      identificationNumber: identificationNumber,
      clientName: clientName,
      locationClient: locationClient,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
      deletedAt: deletedAt,
      isSynced: isSynced,
    ));
  }

  Result<Client> markAsDeleted() {
    return Success(Client._(
      id: id,
      accountId: accountId,
      identificationNumber: identificationNumber,
      clientName: clientName,
      locationClient: locationClient,
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(), 
      isSynced: false,
    ));
  }
  
  Client copyWith({
    String? clientName,
    String? locationClient,
    bool? isSynced,
  }) {
    return Client._(
      id: id,
      accountId: accountId,
      identificationNumber: identificationNumber,
      clientName: clientName ?? this.clientName,
      locationClient: locationClient ?? this.locationClient,
      updatedAt: DateTime.now(),
      deletedAt: deletedAt,
      isSynced: isSynced ?? false,
    );
  }

  @override
  List<Object?> get props => [id, accountId, identificationNumber, clientName, locationClient, updatedAt, deletedAt, isSynced];
}