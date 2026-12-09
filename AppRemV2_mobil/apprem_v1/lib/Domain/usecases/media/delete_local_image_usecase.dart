import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';

class DeleteLocalImageUsecase {
  final CameraServices _cameraServices;

  DeleteLocalImageUsecase(this._cameraServices);

  Future<Result<void>>call(String imagePath) async{
    if(imagePath.trim().isEmpty){
      return const Success(null);
    }
    return await _cameraServices.deleteLocalImage(imagePath);
  }
}