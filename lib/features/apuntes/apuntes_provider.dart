import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../../datos/repositorio.dart';
import '../temario/temario_provider.dart';
import 'modelos.dart';

final _carpetasStream = StreamProvider<List<Carpeta>>((ref) => ref.watch(repositorioProvider).verCarpetas());
final _archivosStream = StreamProvider<List<Archivo>>((ref) => ref.watch(repositorioProvider).verArchivos());

/// Todos los bloques y carpetas de todas las asignaturas.
final carpetasProvider = Provider<List<Carpeta>>((ref) => ref.watch(_carpetasStream).value ?? const []);

/// Todos los archivos de apuntes.
final archivosProvider = Provider<List<Archivo>>((ref) => ref.watch(_archivosStream).value ?? const []);

/// Carpetas, temas y archivos juntos, para recorrerlos.
final arbolApuntesProvider = Provider<ArbolApuntes>(
  (ref) => ArbolApuntes(
    carpetas: ref.watch(carpetasProvider),
    temas: ref.watch(temasProvider),
    archivos: ref.watch(archivosProvider),
  ),
);

/// Los últimos archivos que has abierto (para "Seguir leyendo").
final recientesProvider = Provider<List<Archivo>>((ref) {
  final abiertos = ref.watch(archivosProvider).where((a) => a.abiertoEn != null).toList()
    ..sort((a, b) => b.abiertoEn!.compareTo(a.abiertoEn!));
  return abiertos.take(6).toList();
});

/// Cómo se ordenan los archivos de una carpeta o de un tema.
enum OrdenArchivos {
  porNombre('Por nombre'),
  recientes('Más recientes'),
  porTipo('Por tipo');

  const OrdenArchivos(this.etiqueta);

  final String etiqueta;
}

class OrdenArchivosNotifier extends Notifier<OrdenArchivos> {
  static const _clave = 'apuntes.ordenArchivos';

  @override
  OrdenArchivos build() {
    final guardado = ref.watch(preferenciasProvider).getString(_clave);
    return OrdenArchivos.values.where((o) => o.name == guardado).firstOrNull ?? OrdenArchivos.porNombre;
  }

  void cambiar(OrdenArchivos orden) {
    state = orden;
    ref.read(preferenciasProvider).setString(_clave, orden.name);
  }
}

final ordenArchivosProvider = NotifierProvider<OrdenArchivosNotifier, OrdenArchivos>(OrdenArchivosNotifier.new);

List<Archivo> ordenarArchivos(List<Archivo> archivos, OrdenArchivos orden) {
  final lista = [...archivos];
  int porNombre(Archivo a, Archivo b) => compararNatural(a.nombre, b.nombre);
  switch (orden) {
    case OrdenArchivos.porNombre:
      lista.sort(porNombre);
    case OrdenArchivos.recientes:
      DateTime cuando(Archivo a) => a.abiertoEn ?? a.anadidoEn ?? DateTime(2000);
      lista.sort((a, b) {
        final r = cuando(b).compareTo(cuando(a));
        return r != 0 ? r : porNombre(a, b);
      });
    case OrdenArchivos.porTipo:
      lista.sort((a, b) {
        final r = a.tipo.index.compareTo(b.tipo.index);
        return r != 0 ? r : porNombre(a, b);
      });
  }
  return lista;
}
