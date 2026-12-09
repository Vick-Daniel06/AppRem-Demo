
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui'as ui;
import 'dart:typed_data';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/services_interfaces/signature_services.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:uuid/uuid.dart';

class SignatureServiceImpl implements SignatureService {
  //Recommended maximum resolution for PDF signatures and cloud backup
  static const int _maxOutputWidth = 600;
  static const int _maxOutputHeight = 248;
  //Internal margin around the trimmed stroke
  static const int _cropPaddingPx = 12;
  //Limit (1 MB)
  static const int _hardServerLimitBytes = 1024 * 1024;

  @override
  Future<Result<String>> saveSignature({
    required Uint8List pngBytes,
    required SignatureOwner owner,
  })async{
    try{
      if(pngBytes.isEmpty){
        return const Failure('La firma está vacía. Por favor traza una firma.');
      }
      if(!_hasValidPngMagicBytes(pngBytes)){
        return const Failure(
          'El formato de la firma no es un archivo PNG valido.',
        );
      }

      final optimisedBytes = await _trimAndResizePng(pngBytes);
      if(optimisedBytes == null){
        return const Failure(
          'No se detectaron trazos visibles en el lienzo de la firma.',
        );
      }

      if(optimisedBytes.lengthInBytes > _hardServerLimitBytes){
        return const Failure(
          'La image de la firma excede el tamaño máximo permitido de 1 MB.',
        );
      }
      final permanentPath = await _savePermanently(bytes: optimisedBytes, owner: owner);
      return Success(permanentPath);
    }catch(e){
      return Failure('Error al procesar y guardar la firma: $e');
    }
  }

  @override
  Future<Result<void>>deleteLocalSignature(String signaturePath) async{
    try{
      final cleanPath = signaturePath.trim();
      if(cleanPath.isEmpty ||
          cleanPath.startsWith('http://') ||
          cleanPath.startsWith('https://')){
            return const Success(null);
          }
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
      return Failure('No se pudo eliminar el archivo local de la firma: $e');
    }
  }

  //helpers
  bool _hasValidPngMagicBytes(Uint8List bytes) {
    if (bytes.length < 8) return false;
    return bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;
  }
//Crop out unnecessary transparent space
  Future<Uint8List?> _trimAndResizePng(Uint8List rawBytes) async {
    ui.Codec? codec;
    ui.Image? original;
    ui.Image? croppedImage;

    try {
      codec = await ui.instantiateImageCodec(rawBytes);
      final frame = await codec.getNextFrame();
      original = frame.image;

      final width = original.width;
      final height = original.height;
      if (width == 0 || height == 0) return null;

      final rawRgba = await original.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (rawRgba == null) return null;

      final pixels = rawRgba.buffer.asUint8List(
        rawRgba.offsetInBytes,
        rawRgba.lengthInBytes,
      );

      // Buscar caja delimitadora (bounding box) de píxeles visibles (alfa > 15)
      int minX = width;
      int minY = height;
      int maxX = -1;
      int maxY = -1;

      for (int y = 0; y < height; y++) {
        final rowOffset = y * width * 4;
        for (int x = 0; x < width; x++) {
          final alpha = pixels[rowOffset + (x * 4) + 3];
          if (alpha > 15) {
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }
      }

      // Lienzo completamente transparente / sin trazos
      if (maxX < minX || maxY < minY) {
        return null;
      }

      final cropLeft = math.max(0, minX - _cropPaddingPx);
      final cropTop = math.max(0, minY - _cropPaddingPx);
      final cropRight = math.min(width, maxX + 1 + _cropPaddingPx);
      final cropBottom = math.min(height, maxY + 1 + _cropPaddingPx);

      final cropWidth = cropRight - cropLeft;
      final cropHeight = cropBottom - cropTop;

      // Escalar hacia abajo manteniendo proporción si supera el límite
      final scaleX = _maxOutputWidth / cropWidth;
      final scaleY = _maxOutputHeight / cropHeight;
      final scale = math.min(1.0, math.min(scaleX, scaleY));

      final targetWidth = math.max(1, (cropWidth * scale).round());
      final targetHeight = math.max(1, (cropHeight * scale).round());

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);

      final srcRect = ui.Rect.fromLTWH(
        cropLeft.toDouble(),
        cropTop.toDouble(),
        cropWidth.toDouble(),
        cropHeight.toDouble(),
      );
      final dstRect = ui.Rect.fromLTWH(
        0,
        0,
        targetWidth.toDouble(),
        targetHeight.toDouble(),
      );

      final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
      canvas.drawImageRect(original, srcRect, dstRect, paint);

      final picture = recorder.endRecording();
      try {
        croppedImage = await picture.toImage(targetWidth, targetHeight);
      } finally {
        picture.dispose();
      }

      final finalPng = await croppedImage.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (finalPng == null) return null;

      return finalPng.buffer.asUint8List(
        finalPng.offsetInBytes,
        finalPng.lengthInBytes,
      );
    } finally {
      croppedImage?.dispose();
      original?.dispose();
      codec?.dispose();
    }
  }

  Future<String> _savePermanently({
    required Uint8List bytes,
    required SignatureOwner owner,
  }) async {
    final appDir = await getApplicationDocumentsDirectory();
    final subFolder =
        owner == SignatureOwner.seller ? 'signatures/sellers' : 'signatures/clients';

    final targetDir = Directory('${appDir.path}/$subFolder');
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final fileName = '${const Uuid().v7()}.png';
    final targetFile = File('${targetDir.path}/$fileName');
    await targetFile.writeAsBytes(bytes, flush: true);

    return targetFile.path;
  }

}