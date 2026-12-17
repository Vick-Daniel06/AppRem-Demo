
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:apprem_v1/Domain/usecases/client/create_client_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/delete_client_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/get_clients_usecase.dart';
import 'package:apprem_v1/Domain/usecases/client/update_client_usecase.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_event.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_state.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

class ClientBloc extends Bloc<ClientEvent, ClientState> {
final GetClientsUsecase _getClients;
  final CreateClientUsecase _createClient;
  final UpdateClientUsecase _updateClient;
  final DeleteClientUsecase _deleteClient;

  ClientBloc({
    required GetClientsUsecase getClients,
    required CreateClientUsecase createClient,
    required UpdateClientUsecase updateClient,
    required DeleteClientUsecase deleteClient,
  })  : _getClients = getClients,
        _createClient = createClient,
        _updateClient = updateClient,
        _deleteClient = deleteClient,
        super(const ClientState()) {
    on<LoadClientsEvent>(_onLoadClients);
    on<SearchClientEvent>(_onSearchClients);
    on<CreateClientEvent>(_onCreateClient);
    on<UpdateClientEvent>(_onUpdateClient);
    on<DeleteClientEvent>(_onDeleteClient);

}
Future<void> _onLoadClients(
    LoadClientsEvent event,
    Emitter<ClientState> emit,
  ) async {
    final effectiveQuery = event.query ?? state.searchQuery;
    emit(state.copyWith(
      status: ClientStatus.loading,
      searchQuery: effectiveQuery,
    ));

    final result = await _getClients(query: effectiveQuery);

    switch (result) {
      case Success(value: final clients):
        emit(state.copyWith(
          status: ClientStatus.loaded,
          clients: clients,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ClientStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onSearchClients(
    SearchClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    final result = await _getClients(query: event.query);

    switch (result) {
      case Success(value: final clients):
        emit(state.copyWith(
          status: ClientStatus.loaded,
          clients: clients,
          searchQuery: event.query,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ClientStatus.error,
          searchQuery: event.query,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onCreateClient(
    CreateClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(state.copyWith(status: ClientStatus.submitting));

    final createResult = await _createClient(
      accountId: event.accountId,
      clientName: event.clientName,
      locationClient: event.locationClient,
    );

    if (createResult is Failure<Client>) {
      emit(state.copyWith(
        status: ClientStatus.error,
        errorMessage: createResult.errorMessage,
      ));
      return;
    }

    final newClient = (createResult as Success<Client>).value;

    final listResult = await _getClients(query: state.searchQuery);
    final updatedList = switch (listResult) {
      Success(value: final list) => list,
      Failure() => [...state.clients, newClient],
    };

    emit(state.copyWith(
      status: ClientStatus.loaded,
      clients: updatedList,
      lastCreatedClient: newClient,
      successMessage: 'Cliente guardado correctamente.',
    ));
  }

  Future<void> _onUpdateClient(
    UpdateClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(state.copyWith(status: ClientStatus.submitting));

    final updateResult = await _updateClient(
      currentClient: event.currentClient,
      clientName: event.clientName,
      locationClient: event.locationClient,
    );

    if (updateResult is Failure<Client>) {
      emit(state.copyWith(
        status: ClientStatus.error,
        errorMessage: updateResult.errorMessage,
      ));
      return;
    }

    final updatedClient = (updateResult as Success<Client>).value;

    final listResult = await _getClients(query: state.searchQuery);
    final updatedList = switch (listResult) {
      Success(value: final list) => list,
      Failure() => state.clients
          .map((c) => c.id == updatedClient.id ? updatedClient : c)
          .toList(),
    };

    emit(state.copyWith(
      status: ClientStatus.loaded,
      clients: updatedList,
      successMessage: 'Cliente actualizado correctamente.',
    ));
  }

  Future<void> _onDeleteClient(
    DeleteClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(state.copyWith(status: ClientStatus.submitting));

    final deleteResult = await _deleteClient(event.client);

    switch (deleteResult) {
      case Success():
        final updatedList =
            state.clients.where((c) => c.id != event.client.id).toList();
        emit(state.copyWith(
          status: ClientStatus.loaded,
          clients: updatedList,
          successMessage: 'Cliente eliminado del catálogo.',
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: ClientStatus.error,
          errorMessage: msg,
        ));
    }
  }
}
