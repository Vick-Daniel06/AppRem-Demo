import 'package:apprem_v1/Domain/entities/client.dart';
import 'package:equatable/equatable.dart';

sealed class ClientEvent extends Equatable {
  const ClientEvent();

  @override
  List<Object?> get props => [];
}

final class LoadClientsEvent extends ClientEvent{
  final String? query;

  const LoadClientsEvent({this.query});

  @override
  List<Object?>get props => [query];
}

final class SearchClientEvent extends ClientEvent{
  final String? query;
  const SearchClientEvent(this.query);

  @override
  List<Object?>get props => [query];
}
final class CreateClientEvent extends ClientEvent{
  final String accountId;
  final String clientName;
  final String locationClient;
  const CreateClientEvent({
    required this.accountId,
    required this.clientName,
    required this.locationClient
  });
  @override
  List<Object?>get props => [accountId,clientName,locationClient];
}
final class UpdateClientEvent extends ClientEvent{
  final Client currentClient;
  final String? clientName;
  final String? locationClient;
  const UpdateClientEvent({
    required this.currentClient,
    this.clientName,
    this.locationClient
  });

  @override
  List<Object?> get props => [currentClient, clientName, locationClient];
}

final class DeleteClientEvent extends ClientEvent{
  final Client client;
  const DeleteClientEvent(this.client);
  @override
  List<Object?>get props =>[client];
}
