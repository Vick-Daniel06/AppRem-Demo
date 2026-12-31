
import 'package:equatable/equatable.dart';

sealed class HistorialEvent extends Equatable {
  const HistorialEvent();

  @override
  List<Object?> get props => [];
}

final class LoadHistoryEvent extends HistorialEvent{
  /// true to pull-to-refresh
  final bool isRefresh;
  const LoadHistoryEvent({this.isRefresh = false});

  @override
  List<Object?> get props => [isRefresh];
}
final class LoadMoreHistoryEvent extends HistorialEvent {
  const LoadMoreHistoryEvent();
}
//Detail from a remission
final class LoadRemissionDetailEvent extends HistorialEvent{
  final String remissionId;
  const LoadRemissionDetailEvent(this.remissionId);
  @override
  List<Object?>get props =>[remissionId];
}
final class ClearSelectedRemissionEvent extends HistorialEvent{
  const ClearSelectedRemissionEvent();
}
//Filter the historial with the client name and the folio
final class SearchHisotryEvent extends HistorialEvent{
  final String query;
  const SearchHisotryEvent(this.query);

  @override
  List<Object?>get props => [query];
}
