import 'dart:io';

import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/camera_services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';


class CameraServiceImpl implements CameraServices{
  final ImagePicker _picker;
  //Evidance (~150 KB)
  static const int _targetEvidanceMaxBytes = 150 * 1024;
  //Logo PNG(~250 KB)
  static const int _targetLogoMaxBytes = 250 * 1024;
  //The size limit(1 MB)
  static const int _hardServerLimitBytes = 1024 * 1024;

  CameraServiceImpl({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  @override
  Future<Result<String?>> captureAndCompressImage({
    required ImageCaptureSource source,
    required ImageCategory category,
  }) async{
    try{
      final imageSource = source == ImageCaptureSource.camera ? ImageSource.camera : ImageSource.gallery;

      //avoid loading 48MP RAW photos into RAM
      final pickedFile = await _picker.pickImage(source: imageSource, maxWidth: 1600, maxHeight: 1600);
      //normal cancelation
      if(pickedFile == null){
        return const Success(null);
      }
      final processd = await _compressImage(
        sourcePath: pickedFile.path,
        category: category,
      );
      if(processd == null){
        return const Failure(
          'No se pudo procesar ni comprimir la imagen seleccionada',
        );
      }
      if(processd.bytes.lengthInBytes > _hardServerLimitBytes){
        return const Failure(
          'La imagen excede el tamaño máximo permitido de 1 MB.',
        );
      }
      //Save in the directorty
      final permanentPath = await _savePermanently(
        bytes: processd.bytes, category: category, extension: processd.extension,
        );
      if(source == ImageCaptureSource.camera){
        await _tryDeleteTempFile(pickedFile.path);
      }

      return Success(permanentPath);
      
    }catch(e){
      return Failure('Error al capturar o procesar la imagen: $e');
    }
  }

  @override
  Future<Result<void>> deleteLocalImage(String imagePath) async{
    try{
      final cleanPath = imagePath.trim();
      if(cleanPath.isEmpty ||
          cleanPath.startsWith('http://') ||
          cleanPath.startsWith('https://')){
            return const Success(null);
          }
      // only delete files in the direcotry of the app
      final appDir = await getApplicationDocumentsDirectory();
      if(!cleanPath.startsWith(appDir.path)){
        return const Success(null);
      } 

      final file = File(cleanPath);
      if(await file.exists()){
        await file.delete();
      }
      return const Success(null);
    }catch(e){
      return Failure('No se pudo eliminar la imagen local: $e');
    }
  }

//HELPERS
  Future<({Uint8List bytes, String extension})?> _compressImage({
    required String sourcePath,
    required ImageCategory category,
  })async{
    final isSourcePng = sourcePath.toLowerCase().endsWith('.png');

    if(category == ImageCategory.companyLogo && isSourcePng){
      final pngBytes = await FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: 512,
        minHeight: 512,
        format: CompressFormat.png,
      );
      if(pngBytes != null && pngBytes.lengthInBytes <= _targetLogoMaxBytes){
        return (bytes: pngBytes, extension: 'png');
      }
    }
    //Compress JPEG
    const steps = <({int dimension, int quality})>[
      (dimension: 1024, quality: 75),
      (dimension: 1024, quality: 55),
      (dimension: 800, quality: 45),
      (dimension: 640, quality: 35),
    ];

    Uint8List? lastBytes;
    for(final step in steps){
      final compressed = await FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: step.dimension,
        minHeight: step.dimension,
        quality: step.quality,
        format: CompressFormat.jpeg,
      );
      if(compressed == null) continue;
      lastBytes = compressed;

      if(compressed.lengthInBytes <= _targetEvidanceMaxBytes){
        return (bytes: compressed, extension: 'jpg');
      }
    }
    if(lastBytes == null) return null;
    return (bytes: lastBytes, extension: 'jpg');
  }
  Future<String> _savePermanently({
    required Uint8List bytes,
    required ImageCategory category,
    required String extension,
  }) async{
    final appDir = await getApplicationDocumentsDirectory();
    final subFolder = category == ImageCategory.companyLogo ? 'logos' : 'evidances';

    final targetDir = Directory('${appDir.path}/$subFolder');
    if(!await targetDir.exists()){
      await targetDir.create(recursive: true);
    }

    final fileName = '${const Uuid().v7()}.$extension';
    final targetFile = File('${targetDir.path}/$fileName');
    await targetFile.writeAsBytes(bytes, flush: true);

    return targetFile.path;
  }

  Future<void>_tryDeleteTempFile(String path) async{
    try{
      final tempFile = File(path);
      if(await tempFile.exists()){
        await tempFile.delete();
      }
    }catch(_){
      // No interrumpir el flujo si el SO ya liberó el archivo temporal
    }
  }

}