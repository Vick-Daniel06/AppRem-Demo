import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';

class DeleteLocalSignatureUsecase {
  final SignatureService _signatureService;

  DeleteLocalSignatureUsecase(this._signatureService);

  Future<Result<void>>call(String signaturePath) async{
    if(signaturePath.trim().isEmpty){
      return const Success(null);
    }
    return await _signatureService.deleteLocalSignature(signaturePath);
  }
}