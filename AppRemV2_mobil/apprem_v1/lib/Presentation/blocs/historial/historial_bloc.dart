import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/usecases/remission/generate_pdf_and_share_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_historial_remission_use_case.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_remission_by_id_use_case.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_event.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HistorialBloc extends Bloc<HistorialEvent, HistorialState> {
final GetHistorialRemissionUseCase _getRemissionsHistory;
  final GetRemissionByIdUseCase _getRemissionById;

  static const int _pageSize = 20;

  HistorialBloc({
    required GetHistorialRemissionUseCase getRemissionsHistory,
    required GetRemissionByIdUseCase getRemissionById,
  })  : _getRemissionsHistory = getRemissionsHistory,
        _getRemissionById = getRemissionById,
        super(const HistorialState()) {
    on<LoadHistoryEvent>(_onLoadHistory);
    on<LoadMoreHistoryEvent>(_onLoadMoreHistory);
    on<LoadRemissionDetailEvent>(_onLoadRemissionDetail);
    on<ClearSelectedRemissionEvent>(_onClearSelectedRemission);
  }
Future<void> _onLoadHistory(
    LoadHistoryEvent event,
    Emitter<HistorialState> emit,
  ) async {
    if (!event.isRefresh) {
      emit(state.copyWith(status: HistoryStatus.loading));
    }

    final result = await _getRemissionsHistory(
      limit: _pageSize,
      offset: 0,
    );

    switch (result) {
      case Success(value: final remissions):
        emit(state.copyWith(
          status: HistoryStatus.loaded,
          remissions: remissions,
          hasReachedMax: remissions.length < _pageSize,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: HistoryStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onLoadMoreHistory(
    LoadMoreHistoryEvent event,
    Emitter<HistorialState> emit,
  ) async {
    if (state.hasReachedMax ||
        state.isLoadingMore ||
        state.status == HistoryStatus.loading) {
      return;
    }

    emit(state.copyWith(status: HistoryStatus.loadingMore));

    final result = await _getRemissionsHistory(
      limit: _pageSize,
      offset: state.remissions.length,
    );

    switch (result) {
      case Success(value: final nextPage):
        final existingIds = state.remissions.map((r) => r.id).toSet();
        final uniqueItems =
            nextPage.where((r) => !existingIds.contains(r.id)).toList();

        emit(state.copyWith(
          status: HistoryStatus.loaded,
          remissions: [...state.remissions, ...uniqueItems],
          hasReachedMax: nextPage.length < _pageSize,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: HistoryStatus.error,
          errorMessage: msg,
        ));
    }
  }

  Future<void> _onLoadRemissionDetail(
    LoadRemissionDetailEvent event,
    Emitter<HistorialState> emit,
  ) async {
    emit(state.copyWith(status: HistoryStatus.loadingDetail));

    final result = await _getRemissionById(event.remissionId);

    switch (result) {
      case Success(value: final remission):
        emit(state.copyWith(
          status: HistoryStatus.loaded,
          selectedRemission: remission,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: HistoryStatus.error,
          errorMessage: msg,
        ));
    }
  }

  void _onClearSelectedRemission(
    ClearSelectedRemissionEvent event,
    Emitter<HistorialState> emit,
  ) {
    emit(state.copyWith(
      status: HistoryStatus.loaded,
      clearSelectedRemission: true,
    ));
  }
 
}