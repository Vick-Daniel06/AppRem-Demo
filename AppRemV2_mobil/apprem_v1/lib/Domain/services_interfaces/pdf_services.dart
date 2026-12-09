
import 'dart:typed_data';

import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';

abstract class PdfServices {
/// Build the PDF document in memory based on the delivery note snapshots.
  Future<Result<Uint8List>> generateRemissionPdf(
    Remission remission, {
    String? clientLocation,
    String? sellerName,
  });

  /// Opens the operating system's native interface (WhatsApp, email, files, etc.)
  Future<Result<void>> sharePdf({
    required Uint8List pdfBytes,
    required String fileName,
  });

  /// opens the system's native print preview
  Future<Result<void>> previewOrPrintPdf({
    required Uint8List pdfBytes,
    required String documentName,
  });
}