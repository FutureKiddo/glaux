import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../escritorio/ancho_paginas.dart';
import 'colores_comfy.dart';
import 'marmol.dart';

/// Radios de las esquinas (estilo Mármol: tarjetas de 18, botones en píldora).
abstract final class Radios {
  static const double tarjetaGrande = 22;
  static const double tarjetaPequena = 16;
  static const double boton = 14;
}

/// Barras de estado y de navegación transparentes, con iconos que se ven en cada tema.
SystemUiOverlayStyle estiloBarras(Brightness brillo) {
  final iconos = brillo == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconos,
    statusBarBrightness: brillo,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: iconos,
    systemNavigationBarContrastEnforced: false,
  );
}

/// Construye el tema completo de la app a partir de los colores elegidos.
ThemeData construirTema(ColoresComfy c) {
  final esquema = ColorScheme(
    brightness: c.brillo,
    primary: c.acento,
    onPrimary: c.sobreAcento,
    primaryContainer: c.acento,
    onPrimaryContainer: c.sobreAcento,
    secondary: c.acento,
    onSecondary: c.sobreAcento,
    secondaryContainer: c.superficie2,
    onSecondaryContainer: c.texto,
    tertiary: c.tarjetaMedia.texto,
    onTertiary: c.tarjetaMedia.fondo,
    error: c.esOscuro ? const Color(0xFFFFB4A8) : const Color(0xFFB3362A),
    onError: c.esOscuro ? c.sobreAcento : const Color(0xFFFFF8F6),
    surface: c.fondo,
    onSurface: c.texto,
    onSurfaceVariant: c.textoSecundario,
    surfaceContainerLowest: c.fondo,
    surfaceContainerLow: c.superficie,
    surfaceContainer: c.superficie,
    surfaceContainerHigh: c.superficie2,
    surfaceContainerHighest: c.superficie2,
    outline: c.textoSecundario,
    outlineVariant: c.superficie2,
    // Sombra muy oscura pero sin llegar al negro puro.
    shadow: const Color(0xFF0E0D12),
    scrim: const Color(0xFF0E0D12),
    inverseSurface: c.texto,
    onInverseSurface: c.fondo,
    inversePrimary: c.acentoTexto,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    fontFamily: Marmol.cuerpo,
  );
  final textos = _textos(base.textTheme, c);
  const formaBoton = StadiumBorder();
  final estiloBoton = textos.labelLarge!.copyWith(
    fontFamily: Marmol.titulos,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );
  // Mármol: los botones son píldoras (al pulsarlos se hunden un poco, sin cambiar de forma).
  final formaExpresiva = WidgetStateProperty.all<OutlinedBorder>(const StadiumBorder());
  const morfo = Duration(milliseconds: 180);

  return base.copyWith(
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      ...const PageTransitionsTheme().builders,
      TargetPlatform.android: const PredictiveBackPageTransitionsBuilder(),
      // En el ordenador, las páginas que se abren encima van centradas (escritorio/ancho_paginas.dart).
      TargetPlatform.windows: const TransicionesEscritorio(FadeForwardsPageTransitionsBuilder()),
      TargetPlatform.linux: const TransicionesEscritorio(FadeForwardsPageTransitionsBuilder()),
      TargetPlatform.macOS: const TransicionesEscritorio(FadeForwardsPageTransitionsBuilder()),
    }),
    scaffoldBackgroundColor: c.fondo,
    canvasColor: c.fondo,
    textTheme: textos,
    extensions: [c],
    appBarTheme: AppBarTheme(
      systemOverlayStyle: estiloBarras(c.brillo),
      backgroundColor: c.fondo,
      foregroundColor: c.texto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textos.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: c.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.tarjetaGrande)),
    ),
    // Barra inferior: indicador de la pestaña activa en el color de acento.
    // (Transparente: va encima de un cristal, navegacion.dart.)
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 70,
      indicatorColor: c.acento,
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (estados) => textos.labelMedium!.copyWith(
          color: estados.contains(WidgetState.selected) ? c.texto : c.textoSecundario,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (estados) => IconThemeData(
          size: 24,
          color: estados.contains(WidgetState.selected) ? c.sobreAcento : c.textoSecundario,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.acento,
        foregroundColor: c.sobreAcento,
        disabledBackgroundColor: c.superficie2,
        disabledForegroundColor: c.textoSecundario,
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: estiloBoton,
        animationDuration: morfo,
      ).copyWith(shape: formaExpresiva),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.acentoTexto,
        minimumSize: const Size(48, 48),
        shape: formaBoton,
        textStyle: estiloBoton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.texto,
        side: BorderSide(color: c.textoSecundario.withValues(alpha: 0.4), width: 1.5),
        minimumSize: const Size(64, 52),
        textStyle: estiloBoton,
        animationDuration: morfo,
      ).copyWith(shape: formaExpresiva),
    ),
    // Botones flotantes planos (sin sombra), como el resto de la app.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.acento,
      foregroundColor: c.sobreAcento,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.texto, minimumSize: const Size(48, 48)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: c.superficie,
        foregroundColor: c.texto,
        selectedBackgroundColor: c.acento,
        selectedForegroundColor: c.sobreAcento,
        side: BorderSide(color: c.superficie2, width: 1),
        textStyle: textos.labelLarge,
        minimumSize: const Size(48, 48),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.superficie2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      hintStyle: textos.bodyLarge!.copyWith(color: c.textoSecundario),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radios.boton),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radios.boton),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radios.boton),
        borderSide: BorderSide(color: c.acentoTexto, width: 2),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.acentoTexto,
      selectionColor: c.acento.withValues(alpha: 0.45),
      selectionHandleColor: c.acentoTexto,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.superficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: textos.titleLarge,
      contentTextStyle: textos.bodyMedium!.copyWith(color: c.textoSecundario),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.superficie2,
      contentTextStyle: textos.bodyMedium,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.boton)),
    ),
    dividerTheme: DividerThemeData(color: c.superficie2, thickness: 1, space: 1),
    // Mármol: casillas blancas con la marca negra, interruptores blanco y negro.
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (e) => e.contains(WidgetState.selected) ? c.acento : Colors.transparent,
      ),
      checkColor: WidgetStatePropertyAll(c.sobreAcento),
      side: BorderSide(color: c.textoSecundario, width: 1.6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (e) => e.contains(WidgetState.selected) ? c.sobreAcento : c.textoSecundario,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (e) => e.contains(WidgetState.selected) ? c.acento : c.superficie2,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.superficie2,
      selectedColor: c.acento,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: textos.labelLarge,
      secondaryLabelStyle: textos.labelLarge!.copyWith(color: c.sobreAcento),
      checkmarkColor: c.sobreAcento,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.superficie,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.textoSecundario.withValues(alpha: 0.5),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.superficie2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: textos.bodyLarge,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.acento,
      linearTrackColor: c.superficie2,
      circularTrackColor: c.superficie2,
    ),
    // Flecha de "atrás" con el mismo estilo redondeado que el resto de iconos.
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(Symbols.arrow_back_rounded),
      closeButtonIconBuilder: (_) => const Icon(Symbols.close_rounded),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.textoSecundario,
      titleTextStyle: textos.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: textos.bodySmall!.copyWith(color: c.textoSecundario),
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radios.tarjetaPequena)),
    ),
  );
}

/// Mármol: títulos en Inter Tight muy negros (800) y apretados; el resto en Inter.
TextTheme _textos(TextTheme t, ColoresComfy c) {
  TextStyle? titulo(TextStyle? estilo, FontWeight w, {double espacio = -0.4}) =>
      estilo?.copyWith(fontFamily: Marmol.titulos, fontWeight: w, letterSpacing: espacio);
  TextStyle? peso(TextStyle? estilo, FontWeight w) => estilo?.copyWith(fontWeight: w);
  const w800 = FontWeight.w800;
  const w700 = FontWeight.w700;
  return t
      .copyWith(
        displayLarge: titulo(t.displayLarge, w800, espacio: -1.6),
        displayMedium: titulo(t.displayMedium, w800, espacio: -1.2),
        displaySmall: titulo(t.displaySmall, w800, espacio: -1),
        headlineLarge: titulo(t.headlineLarge, w800, espacio: -0.9),
        headlineMedium: titulo(t.headlineMedium, w800, espacio: -0.7),
        headlineSmall: titulo(t.headlineSmall, w800, espacio: -0.5),
        titleLarge: titulo(t.titleLarge, w800),
        titleMedium: titulo(t.titleMedium, w700, espacio: -0.2),
        titleSmall: titulo(t.titleSmall, w700, espacio: -0.1),
        labelLarge: peso(t.labelLarge, FontWeight.w600),
        labelMedium: peso(t.labelMedium, FontWeight.w600),
        labelSmall: peso(t.labelSmall, FontWeight.w600),
        bodyLarge: peso(t.bodyLarge, FontWeight.w500),
        bodyMedium: peso(t.bodyMedium, FontWeight.w400),
        bodySmall: peso(t.bodySmall, FontWeight.w400),
      )
      .apply(bodyColor: c.texto, displayColor: c.texto);
}
