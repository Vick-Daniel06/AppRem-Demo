import 'package:apprem_v1/Domain/core/result.dart';

enum ImageCaptureSource {camera, gallery}
enum ImageCategory {evidence, companyLogo}

abstract class CameraServices {
  //open camera or galery, save and compress the image and retorn the local rute
  Future<Result<String?>> captureAndCompressImage({
    required ImageCaptureSource source,
    required ImageCategory category,
  });
  //delete a local image
  Future<Result<void>> deleteLocalImage(String imagePath);
}