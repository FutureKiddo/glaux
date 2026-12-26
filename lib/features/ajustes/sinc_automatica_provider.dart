// La sincronización automática por Wi-Fi (lib/datos/sinc_automatica.dart) dentro de la app:
// un solo motor para toda la app, que arranca Navegacion al abrirse.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';
import '../../datos/repositorio.dart';
import '../../datos/sinc_automatica.dart';
import '../apuntes/archivos.dart';

final sincAutomaticaProvider = Provider<SincAutomatica>((ref) {
  final s = SincAutomatica(
    db: ref.read(baseDatosProvider),
    prefs: ref.read(preferenciasProvider),
    // El nombre de verdad ("el móvil", "el PC"...) lo pone Navegacion, que sabe el tamaño de la pantalla.
    nombre: 'otro aparato',
    archivos: ref.read(almacenArchivosProvider),
  );
  ref.onDispose(s.parar);
  return s;
});
