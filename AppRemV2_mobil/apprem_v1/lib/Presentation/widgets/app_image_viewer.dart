import 'dart:io';

import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Visor híbrido de imágenes (Sección 1, Regla 8 y Sección 3 — UI_DESIGN_GUIDE.md).
/// Soporta URLs remotas (`http://`, `https://`) y rutas de archivos locales (`/data/...`),
/// mostrando [placeholder] de forma segura si la ruta es nula, no existe o falla al cargar.
class AppImageViewer extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? placeholder;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const AppImageViewer({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.width,
    this.height,
    this.borderRadius,
  });

  Widget _buildFallback() {
    if (placeholder != null) {
      return SizedBox(
        width: width,
        height: height,
        child: placeholder,
      );
    }

    return Container(
      width: width,
      height: height,
      color: AppColors.petrolLight,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.petrolAccent,
        size: 24,
      ),
    );
  }

  Widget _applyClipping(Widget child) {
    if (borderRadius == null) return child;
    return ClipRRect(
      borderRadius: borderRadius!,
      child: child,
    );
  }

  bool _isRemoteUrl(String value) {
    final lower = value.toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  bool _localFileExists(String filePath) {
    try {
      return File(filePath).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanPath = path?.trim() ?? '';
    if (cleanPath.isEmpty) {
      return _applyClipping(_buildFallback());
    }

    if (_isRemoteUrl(cleanPath)) {
      return _applyClipping(
        Image.network(
          cleanPath,
          key: ValueKey(cleanPath),
          width: width,
          height: height,
          fit: fit,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              width: width,
              height: height,
              color: AppColors.scaffoldBg,
              alignment: Alignment.center,
              child: const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.petrolAccent,
                ),
              ),
            );
          },
          errorBuilder: (_, _, _) => _buildFallback(),
        ),
      );
    }

    if (!_localFileExists(cleanPath)) {
      return _applyClipping(_buildFallback());
    }

    return _applyClipping(
      Image.file(
        File(cleanPath),
        key: ValueKey(cleanPath),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _buildFallback(),
      ),
    );
  }
}
