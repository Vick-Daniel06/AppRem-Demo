
import 'dart:typed_data';

import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/services_interfaces/pdf_services.dart';

class GenerateRemissionPdfUsecase {
  final PdfServices _pdfServices;
  GenerateRemissionPdfUsecase(this._pdfServices);

  Future<Result<Uint8List>> call({
    required Remission remission,
    String? clientLocation,
    String? sellerName,
  }) async{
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
    return await _pdfServices.generateRemissionPdf(remission, clientLocation: clientLocation, sellerName: sellerName);
  }
}