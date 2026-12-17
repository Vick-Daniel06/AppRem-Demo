
import 'dart:typed_data';

import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/services_interfaces/pdf_services.dart';

class GeneratePdfAndShareUseCase {
  final PdfServices _pdfServices;
  GeneratePdfAndShareUseCase(this._pdfServices);

  Future<Result<void>> call({
    required Remission remission,
    String? clientLocation,
    String? sellerName,
    Uint8List? preGenerateBytes,
  }) async {
    if(remission.folio.trim().isEmpty){
      return const Failure(
        'La remisión no cuenta con un folio válido para generar el PDF.',
      );
    }
    if(remission.details.isEmpty){
      return const Failure(
        'No se puede generar un PDF de una remisión sin productos.',
      );
    }
    late final Uint8List pdfBytes;
    if(preGenerateBytes != null && preGenerateBytes.isNotEmpty){
      pdfBytes = preGenerateBytes;
    } else{

    final pdfResult = await _pdfServices.generateRemissionPdf(
      remission,
      clientLocation: clientLocation,
      sellerName: sellerName,
    );
    if(pdfResult is Failure<Uint8List>){
      return Failure(pdfResult.errorMessage);
    }
    final pdfBytes = (pdfResult as Success<Uint8List>).value;
    }
    final safeFolio = remission.folio
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final fileName = 'Remision_$safeFolio.pdf';

    return await _pdfServices.sharePdf(pdfBytes: pdfBytes, fileName: fileName);
  }
}