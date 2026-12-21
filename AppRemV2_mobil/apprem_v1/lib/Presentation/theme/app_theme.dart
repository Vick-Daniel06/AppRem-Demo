import 'package:flutter/material.dart';

/// Paleta oficial de AppRem V2 (Sección 2 — UI_DESIGN_GUIDE.md).
/// Dirección visual: Utilitario limpio de alto contraste (Azul Marino + Azul Petróleo)
/// sobre superficies claras, optimizado para lectura en exteriores.
abstract final class AppColors {
  /// Cabeceras principales (Home y tarjetas hero), folios y títulos clave.
  /// Coincide 100% con el PDF.
  static const Color navyPrimary = Color(0xFF1E3A5F);

  /// Color de acción principal: CTA "Nueva Remisión", FAB `+`, ícono activo
  /// de la barra inferior, botones primarios (`FilledButton`) y links.
  static const Color petrolAccent = Color(0xFF0E7490);

  /// Fondos suaves de chips (`Unidad`/`Peso`/`Metro`), íconos en contenedores
  /// y tarjetas de acceso rápido en `SearchPage`.
  static const Color petrolLight = Color(0xFFE0F2FE);

  /// Borde sutil de elementos destacados o seleccionados.
  static const Color petrolBorder = Color(0xFFBAE6FD);

  /// Fondo general de todas las pantallas para resaltar tarjetas blancas sin sombras.
  static const Color scaffoldBg = Color(0xFFF4F6F8);

  /// Tarjetas, barras de búsqueda, modales (`BottomSheet`) y barra inferior.
  static const Color surfaceWhite = Color(0xFFFFFFFF);

  /// Borde de 1 px de tarjetas, inputs y divisores.
  static const Color borderNeutral = Color(0xFFD0D7DE);

  /// Nombres, montos y textos principales (contraste máximo en exteriores).
  static const Color textPrimary = Color(0xFF111827);

  /// Fechas, ubicaciones, etiquetas y subtítulos.
  static const Color textSecondary = Color(0xFF57606A);

  /// Confirmaciones, check de firma capturada, suscripción activa y "Guardar Remisión".
  static const Color successGreen = Color(0xFF15803D);

  /// Fondo de badges de éxito (ej. "Firmado").
  static const Color successBg = Color(0xFFDCFCE7);

  /// Alertas no bloqueantes ("Falta firma del vendedor", "Solo local / Sin respaldo").
  static const Color warningAmber = Color(0xFFD97706);

  /// Fondo de avisos ámbar.
  static const Color warningBg = Color(0xFFFEF3C7);

  /// Botón eliminar (Soft Delete), errores de validación inline y SnackBar de error.
  static const Color dangerRed = Color(0xFFDC2626);

  /// Fondo suave de apoyo para avisos de error o validación.
  static const Color dangerBg = Color(0xFFFEE2E2);
}

/// Constantes de espaciado y dimensiones táctiles (Sección 2 — UI_DESIGN_GUIDE.md).
abstract final class AppSpacing {
  static const double screenHorizontal = 16.0;
  static const double sectionGap = 16.0;
  static const double sectionGapLarge = 20.0;
  static const double cardListGap = 10.0;

  static const double cardRadius = 14.0;
  static const double inputRadius = 12.0;
  static const double buttonRadius = 12.0;
  static const double buttonMinHeight = 50.0;
  static const double ctaButtonHeight = 54.0;
}

/// Utilidades tipográficas para cifras financieras, cantidades y folios.
/// Regla Sección 2: todo monto, cantidad y folio aplica `FontFeature.tabularFigures()`.
abstract final class AppTextStyles {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle folioBadge = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: AppColors.navyPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle amountMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle amountLarge = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );

  static const TextStyle quantity = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    fontFeatures: tabularFigures,
  );
}

/// Extensión para aplicar cifras tabulares a cualquier [TextStyle].
extension TabularFiguresTextStyle on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: AppTextStyles.tabularFigures);
}

/// Helper visual estandarizado para retroalimentación de validaciones y BLoCs
/// (Sección 1, Regla 4: éxito en `successGreen`, error/validación en `dangerRed`).
abstract final class AppFeedback {
  static void showError(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.dangerRed,
          behavior: SnackBarBehavior.floating,
          content: Text(
            message,
            style: const TextStyle(
              color: AppColors.surfaceWhite,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          action: (actionLabel != null && onAction != null)
              ? SnackBarAction(
                  label: actionLabel,
                  textColor: AppColors.surfaceWhite,
                  onPressed: onAction,
                )
              : null,
        ),
      );
  }

  static void showSuccess(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successGreen,
          behavior: SnackBarBehavior.floating,
          content: Text(
            message,
            style: const TextStyle(
              color: AppColors.surfaceWhite,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }
}

/// Configuración central de Material 3 para AppRem V2.
abstract final class AppTheme {
  static final ThemeData lightTheme = _buildLightTheme();

  static ThemeData _buildLightTheme() {
    const colorScheme = ColorScheme.light(
      primary: AppColors.petrolAccent,
      onPrimary: AppColors.surfaceWhite,
      primaryContainer: AppColors.petrolLight,
      onPrimaryContainer: AppColors.navyPrimary,
      secondary: AppColors.navyPrimary,
      onSecondary: AppColors.surfaceWhite,
      secondaryContainer: AppColors.petrolLight,
      onSecondaryContainer: AppColors.petrolAccent,
      tertiary: AppColors.successGreen,
      onTertiary: AppColors.surfaceWhite,
      tertiaryContainer: AppColors.successBg,
      onTertiaryContainer: AppColors.successGreen,
      error: AppColors.dangerRed,
      onError: AppColors.surfaceWhite,
      errorContainer: AppColors.dangerBg,
      onErrorContainer: AppColors.dangerRed,
      surface: AppColors.surfaceWhite,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderNeutral,
      outlineVariant: AppColors.borderNeutral,
      surfaceTint: Colors.transparent,
    );

    const inputBorderRadius = BorderRadius.all(
      Radius.circular(AppSpacing.inputRadius),
    );

    const defaultInputBorder = OutlineInputBorder(
      borderRadius: inputBorderRadius,
      borderSide: BorderSide(color: AppColors.borderNeutral, width: 1),
    );

    const focusedInputBorder = OutlineInputBorder(
      borderRadius: inputBorderRadius,
      borderSide: BorderSide(color: AppColors.petrolAccent, width: 1.8),
    );

    const errorInputBorder = OutlineInputBorder(
      borderRadius: inputBorderRadius,
      borderSide: BorderSide(color: AppColors.dangerRed, width: 1.2),
    );

    const focusedErrorInputBorder = OutlineInputBorder(
      borderRadius: inputBorderRadius,
      borderSide: BorderSide(color: AppColors.dangerRed, width: 1.8),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.scaffoldBg,
      canvasColor: AppColors.surfaceWhite,
      dividerColor: AppColors.borderNeutral,

      // Jerarquía tipográfica legible en exteriores
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.navyPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.navyPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        labelMedium: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),

      // AppBar limpia sin sombras ni tinte de superficie
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surfaceWhite,
        foregroundColor: AppColors.navyPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),

      // Tarjetas: Fondo #FFFFFF, elevación 0, borde 1 px #D0D7DE, radio 14 px
      cardTheme: const CardThemeData(
        color: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(AppSpacing.cardRadius),
          ),
          side: BorderSide(color: AppColors.borderNeutral, width: 1),
        ),
      ),

      // Botones primarios (FilledButton): alto mín. 50 px, radio 12 px, texto 15 px semi-negrita
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          minimumSize: const Size(64, AppSpacing.buttonMinHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppSpacing.buttonRadius),
            ),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Botones secundarios con borde neutro y altura táctil consistente
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: AppColors.surfaceWhite,
          minimumSize: const Size(64, AppSpacing.buttonMinHeight),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: const BorderSide(color: AppColors.borderNeutral, width: 1),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppSpacing.buttonRadius),
            ),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // Enlaces y acciones de texto en petrolAccent
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.petrolAccent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // FAB `+` en petrolAccent
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.petrolAccent,
        foregroundColor: AppColors.surfaceWhite,
        elevation: 2,
        focusElevation: 3,
        hoverElevation: 3,
        highlightElevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),

      // Inputs: Fondo #FFFFFF, radio 12 px, borde activo 1.8 px petrolAccent, error dangerRed
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceWhite,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          if (states.contains(WidgetState.error)) {
            return const TextStyle(
              color: AppColors.dangerRed,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            );
          }
          if (states.contains(WidgetState.focused)) {
            return const TextStyle(
              color: AppColors.petrolAccent,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          );
        }),
        errorStyle: const TextStyle(
          color: AppColors.dangerRed,
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        errorMaxLines: 2,
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: defaultInputBorder,
        enabledBorder: defaultInputBorder,
        disabledBorder: defaultInputBorder,
        focusedBorder: focusedInputBorder,
        errorBorder: errorInputBorder,
        focusedErrorBorder: focusedErrorInputBorder,
      ),

      // Barra de navegación inferior: fondo surfaceWhite e ícono activo petrolAccent
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.petrolLight,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AppColors.petrolAccent, size: 24);
          }
          return const IconThemeData(color: AppColors.textSecondary, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AppColors.petrolAccent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),

      // BottomSheets sobre surfaceWhite sin tinte
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceWhite,
        modalBackgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),

      // Diálogos de confirmación limpios con borde 1 px borderNeutral
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: AppColors.borderNeutral, width: 1),
        ),
      ),

      // Divisores de 1 px en borderNeutral
      dividerTheme: const DividerThemeData(
        color: AppColors.borderNeutral,
        thickness: 1,
        space: 1,
      ),

      // Chips suaves en petrolLight (ej. Unidad / Peso / Metro)
      chipTheme: const ChipThemeData(
        backgroundColor: AppColors.petrolLight,
        selectedColor: AppColors.petrolLight,
        surfaceTintColor: Colors.transparent,
        side: BorderSide(color: AppColors.petrolBorder, width: 1),
        labelStyle: TextStyle(
          color: AppColors.navyPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),

      // Selector segmentado (SaleMethod: Unidad, Peso, Metro)
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.petrolLight;
            }
            return AppColors.surfaceWhite;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.petrolAccent;
            }
            return AppColors.textSecondary;
          }),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.borderNeutral, width: 1),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(AppSpacing.buttonRadius),
              ),
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),

      // SnackBars flotantes para retroalimentación clara al usuario
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.navyPrimary,
        contentTextStyle: TextStyle(
          color: AppColors.surfaceWhite,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: AppColors.petrolLight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.petrolAccent,
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}
