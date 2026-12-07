import 'package:flutter/material.dart';

import 'colores.dart';

const fuente = 'PublicSans';

/// Tema de la app a partir de la paleta. Tipografía Public Sans con escala propia.
ThemeData construirTema(ColoresApp c) {
  final esquema = ColorScheme(
    brightness: c.oscuro ? Brightness.dark : Brightness.light,
    primary: c.primario,
    onPrimary: c.sobrePrimario,
    secondary: c.primario,
    onSecondary: c.sobrePrimario,
    // Material 3 usa estos dos en chips seleccionados: sin ellos el texto
    // queda casi del mismo color que el fondo del chip.
    secondaryContainer: c.tinte,
    onSecondaryContainer: c.texto,
    error: c.error,
    onError: c.oscuro ? Colors.black : Colors.white,
    surface: c.superficie,
    onSurface: c.texto,
    surfaceContainerHighest: c.fondo,
    outline: c.linea,
    outlineVariant: c.linea,
  );

  TextStyle t(double size, FontWeight w, {double alto = 1.35, double espaciado = 0}) => TextStyle(
    fontFamily: fuente,
    fontSize: size,
    fontWeight: w,
    height: alto,
    letterSpacing: espaciado,
    color: c.texto,
  );

  final textos = TextTheme(
    headlineMedium: t(26, FontWeight.w800, alto: 1.15, espaciado: -0.4),
    titleLarge: t(20, FontWeight.w800, alto: 1.2, espaciado: -0.2),
    titleMedium: t(17, FontWeight.w700, alto: 1.3),
    titleSmall: t(15, FontWeight.w700),
    bodyLarge: t(15, FontWeight.w400, alto: 1.45),
    bodyMedium: t(14, FontWeight.w400, alto: 1.45),
    bodySmall: t(13, FontWeight.w500, alto: 1.4).copyWith(color: c.textoSuave),
    labelLarge: t(15, FontWeight.w700),
    labelMedium: t(13, FontWeight.w600),
    labelSmall: t(12, FontWeight.w600),
  );

  final bordeCampo = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c.linea, width: 1.5),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: c.fondo,
    fontFamily: fuente,
    textTheme: textos,
    extensions: [c],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: c.fondo,
      foregroundColor: c.texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textos.titleLarge,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textos.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        foregroundColor: c.texto,
        side: BorderSide(color: c.linea, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: textos.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primarioTexto,
        textStyle: textos.labelLarge,
        minimumSize: const Size(44, 44),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.superficie,
      border: bordeCampo,
      enabledBorder: bordeCampo,
      focusedBorder: bordeCampo.copyWith(borderSide: BorderSide(color: c.primario, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: textos.bodyMedium?.copyWith(color: c.textoSuave),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.primario : c.linea),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      labelStyle: textos.labelLarge?.copyWith(color: c.texto),
      secondaryLabelStyle: textos.labelLarge?.copyWith(color: c.texto),
      selectedColor: c.tinte,
      backgroundColor: c.superficie,
      side: BorderSide(color: c.linea),
    ),
    dividerTheme: DividerThemeData(color: c.linea, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.texto,
      contentTextStyle: textos.bodyMedium?.copyWith(color: c.fondo),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}
