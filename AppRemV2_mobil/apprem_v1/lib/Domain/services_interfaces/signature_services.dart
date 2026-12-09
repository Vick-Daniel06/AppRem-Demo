import 'dart:typed_data';
import 'package:apprem_v1/Domain/core/result.dart';

enum SignatureOwner {client, seller}

abstract class SignatureService {
  /// Valida, recorta márgenes vacíos, limita resolución y guarda el PNG en disco permanente.
  /// Devuelve la ruta local definitiva del archivo `.png`.
  Future<Result<String>> saveSignature({
    required Uint8List pngBytes,
    required SignatureOwner owner,
  });

  /// Elimina una firma local previamente guardada (ej. si el usuario vuelve a firmar o limpia su perfil).
  /// Ignora de forma segura URLs remotas (`http`/`https`) y rutas fuera del directorio de la app.
  Future<Result<void>> deleteLocalSignature(String signaturePath);
}