
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:equatable/equatable.dart';

enum ClientStatus {initial, loading, loaded, submitting, error}

class ClientState extends Equatable{
  final ClientStatus status;
  final List<Client> clients;
  final String searchQuery;
  final Client? lastCreatedClient;
  final String? errorMessage;
  final String? successMessage;

  const ClientState({
    this.status = ClientStatus.initial,
    this.clients = const [],
    this.searchQuery = '',
    this.lastCreatedClient,
    this.errorMessage,
    this.successMessage,
  });

  bool get isBusy =>
      status == ClientStatus.loading || status == ClientStatus.submitting;

  
 ClientState copyWith({
    ClientStatus? status,
    List<Client>? clients,
    String? searchQuery,
    Client? lastCreatedClient,
    String? errorMessage,
    String? successMessage,
  }) {
    return ClientState(
      status: status ?? this.status,
      clients: clients ?? this.clients,
      searchQuery: searchQuery ?? this.searchQuery,
      lastCreatedClient: lastCreatedClient,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        clients,
        searchQuery,
        lastCreatedClient,
        errorMessage,
        successMessage,
      ];

}
