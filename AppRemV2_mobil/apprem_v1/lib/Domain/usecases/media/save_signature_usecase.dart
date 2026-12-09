import 'dart:typed_data';

import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';

class SaveSignatureUsecase {
  final SignatureService _signatureService;

  //Limit before the memory process
  static const int _maxRawInputBytes = 5 * 1024 * 1024;

  SaveSignatureUsecase(this._signatureService);

  Future<Result<String>>call({
    required Uint8List pngBytes,
    required SignatureOwner owner,
  })async{
    if(pngBytes.isEmpty){
      return const Failure('Debes trazar una firma antes de guardar.');
    }
    if(pngBytes.lengthInBytes > _maxRawInputBytes){
      return const Failure(
        'Los datos capturados de la firma exceden el tamaño permitido',
      );
    }

    return await _signatureService.saveSignature(pngBytes: pngBytes, owner: owner);
  }
}