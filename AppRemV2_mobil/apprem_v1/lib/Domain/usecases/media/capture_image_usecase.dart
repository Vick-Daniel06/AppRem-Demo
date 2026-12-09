import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';

class CaptureImageUsecase {
  final CameraServices _cameraServices;

  CaptureImageUsecase(this._cameraServices);

  Future<Result<String?>>call({
    required ImageCaptureSource source,
    required ImageCategory category,
  })async{
    return await _cameraServices.captureAndCompressImage(source: source, category: category);
  }
}