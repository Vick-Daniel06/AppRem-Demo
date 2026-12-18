import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:equatable/equatable.dart';

enum HistoryStatus {
  initial,
  loading,
  loaded,
  loadingMore,
  loadingDetail,
  error,
}

class HistorialState extends Equatable {
final HistoryStatus status;
  final List<Remission> remissions;
  final bool hasReachedMax;
  final Remission? selectedRemission;
  final String? errorMessage;
  final String searchQuery;

  const HistorialState({
    this.status = HistoryStatus.initial,
    this.remissions = const [],
    this.hasReachedMax = false,
    this.selectedRemission,
    this.errorMessage,
    this.searchQuery = '',
  });

  bool get isLoadingInitial =>
      status == HistoryStatus.loading && remissions.isEmpty;

  bool get isLoadingMore => status == HistoryStatus.loadingMore;


 HistorialState copyWith({
    HistoryStatus? status,
    List<Remission>? remissions,
    bool? hasReachedMax,
    Remission? selectedRemission,
    bool clearSelectedRemission = false,
    String? exportingRemissionId,
    String? errorMessage,
    String? searchQuery,
  }) {
    return HistorialState(
      status: status ?? this.status,
      remissions: remissions ?? this.remissions,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      selectedRemission: clearSelectedRemission
          ? null
          : (selectedRemission ?? this.selectedRemission),
      errorMessage: errorMessage,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => [
        status,
        remissions,
        hasReachedMax,
        selectedRemission,
        errorMessage,
        searchQuery,
      ];
}
