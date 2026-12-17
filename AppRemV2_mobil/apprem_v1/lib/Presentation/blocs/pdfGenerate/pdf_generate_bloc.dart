
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/usecases/remission/generate_remission_pdf_usecase.dart';
import 'package:apprem_v1/Domain/usecases/remission/get_remission_by_id_use_case.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_event.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:apprem_v1/Domain/usecases/remission/generate_pdf_and_share_use_case.dart';

class PdfGenerateBloc extends Bloc<PdfGenerateEvent, PdfGenerateState> {
  final GeneratePdfAndShareUseCase _generatePdfAndShare;
  final GenerateRemissionPdfUsecase _generateRemissionPdf;

 PdfGenerateBloc({
    required GenerateRemissionPdfUsecase generateRemissionPdf,
    required GeneratePdfAndShareUseCase generatePdfAndShare,
  })  : _generateRemissionPdf = generateRemissionPdf,
        _generatePdfAndShare = generatePdfAndShare,
        super(const PdfGenerateState()) {
    on<GeneratePdfPreviewEvent>(_onGeneratePdfPreview);
    on<SharePdfEvent>(_onSharePdf);
    on<ResetPdfStateEvent>(_onResetPdfState);
  }

Future<void> _onGeneratePdfPreview(
    GeneratePdfPreviewEvent event,
    Emitter<PdfGenerateState> emit,
  ) async {
    if (state.isBusy) return;

    // Si ya tenemos en memoria el PDF de esta misma remisión, evita regenerarlo
    if (state.activeRemissionId == event.remission.id && state.hasPdfReady) {
      emit(state.copyWith(status: PdfGenerateStatus.ready));
      return;
    }

    emit(state.copyWith(
      status: PdfGenerateStatus.generating,
      activeRemissionId: event.remission.id,
      clearPdf: true,
    ));

    final result = await _generateRemissionPdf(
      remission: event.remission,
      clientLocation: event.clientLocation,
      sellerName: event.sellerName,
    );

    switch (result) {
      case Success(value: final bytes):
        emit(state.copyWith(
          status: PdfGenerateStatus.ready,
          activeRemissionId: event.remission.id,
          pdfBytes: bytes,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: PdfGenerateStatus.error,
          errorMessage: msg,
        ));
    }
  }

 Future<void> _onSharePdf(
    SharePdfEvent event,
    Emitter<PdfGenerateState> emit,
  ) async {
    if (state.isBusy) return;

    final cachedBytes = state.activeRemissionId == event.remission.id
        ? state.pdfBytes
        : null;

    emit(state.copyWith(
      status: PdfGenerateStatus.sharing,
      activeRemissionId: event.remission.id,
    ));

    final result = await _generatePdfAndShare(
      remission: event.remission,
      clientLocation: event.clientLocation,
      sellerName: event.sellerName,
      preGenerateBytes: cachedBytes,
    );

    switch (result) {
      case Success():
        // Si veníamos del visor, vuelve a ready conservando los bytes en pantalla
        emit(state.copyWith(
          status: state.hasPdfReady
              ? PdfGenerateStatus.ready
              : PdfGenerateStatus.initial,
        ));
      case Failure(errorMessage: final msg):
        emit(state.copyWith(
          status: PdfGenerateStatus.error,
          errorMessage: msg,
        ));
    }
  }
  void _onResetPdfState(
    ResetPdfStateEvent event,
    Emitter<PdfGenerateState> emit,
  ) {
    emit(const PdfGenerateState());
  }
}
