
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
enum PdfGenerateStatus { initial, generating, ready, sharing, error }

class PdfGenerateState extends Equatable {
  final PdfGenerateStatus status;
  final String? activeRemissionId;
  final Uint8List? pdfBytes;
  final String? errorMessage;

  const PdfGenerateState({
    this.status = PdfGenerateStatus.initial,
    this.activeRemissionId,
    this.pdfBytes,
    this.errorMessage,
  });
  bool get isBusy =>
      status == PdfGenerateStatus.generating ||
      status == PdfGenerateStatus.sharing;

  bool get hasPdfReady => pdfBytes != null && pdfBytes!.isNotEmpty;

  PdfGenerateState copyWith({
    PdfGenerateStatus? status,
    String? activeRemissionId,
    Uint8List? pdfBytes,
    bool clearPdf = false,
    String? errorMessage,
  }) {
    return PdfGenerateState(
      status: status ?? this.status,
      activeRemissionId:
          clearPdf ? null : (activeRemissionId ?? this.activeRemissionId),
      pdfBytes: clearPdf ? null : (pdfBytes ?? this.pdfBytes),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        activeRemissionId,
        pdfBytes,
        errorMessage,
      ];
}
