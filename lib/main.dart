import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
// (material_ui aporta WidgetsFlutterBinding y runApp)

import 'app.dart';
import 'core/formato.dart';
import 'core/preferencias.dart';
import 'datos/mudanza_android.dart';
import 'datos/mudanza_nombre.dart';
import 'escritorio/ventana.dart';
import 'features/mudanza/pantallas_mudanza.dart';

/// Punto de entrada: lo primero que se ejecuta al abrir la app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fechas y números en español de España.
  await initializeDateFormatting(kLocale);
  Intl.defaultLocale = kLocale;

  // Android: la mudanza de la Glaux de antes (era otro paquete) va antes que nada: sin leer los
  // ajustes ni abrir la base de datos. La de antes, ya mudada, se queda aquí y no arranca nada más.
  const mudanza = MudanzaNativa();
  final estado = await mudanza.estado();
  if (estado != null && estado.que != QueMudanza.nada) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    runApp(MudanzaApp(estado: estado, mudanza: mudanza, alSeguir: arrancarGlaux));
    return;
  }
  await arrancarGlaux();
}

/// La app de siempre (también después de la mudanza: «Empezar de cero» o la guía de después).
Future<void> arrancarGlaux() async {
  // Lucero ahora es Glaux: lo de antes se copia a los sitios nuevos (una vez, antes de leer nada).
  await mudarDatosDeLucero();

  // Ajustes guardados en el móvil (nombre, bienvenida...).
  final prefs = await SharedPreferences.getInstance();

  // En Windows: la ventana de Glaux (su barra de título, su tamaño, Mica...).
  await Ventana.preparar(prefs);

  // El lector de PDF de Apuntes.
  try {
    await pdfrxFlutterInitialize();
  } on Object {
    // Sin él se pueden seguir abriendo los PDF con otra app.
  }

  // La app se dibuja también detrás de las barras del sistema (transparentes).
  // El color de sus iconos lo pone app.dart según el tema.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // ProviderScope: el "almacén" de Riverpod donde viven todos los datos.
  runApp(ProviderScope(
    overrides: [preferenciasProvider.overrideWithValue(prefs)],
    child: const AppEstudios(),
  ));
}
