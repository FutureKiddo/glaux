// Lo que viaja por el ecosistema (tus apps conectadas): aparatos, eventos y
// el estado de la conexión. El formato está en supabase/ECOSISTEMA.md.
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/plataforma.dart';

/// Glaux en el servidor del ecosistema (antes 'lucero'; el servidor copia lo viejo a lo nuevo y al
/// revés mientras haya apps sin actualizar, así que aquí solo se usan los nombres nuevos).
const tipoGlaux = 'glaux';

/// La clave del resumen que publica el Glaux principal (antes 'lucero.resumen').
const claveResumenGlaux = 'glaux.resumen';

/// El nombre que propone Glaux para este aparato en la casa: «Glaux (Móvil)», «Glaux (Tablet)»,
/// «Glaux (PC)»... El mismo a mano que al entrar solo con Elysium Móvil.
String nombreGlauxPorDefecto({required double ladoCorto}) {
  final n = nombreAparato(ladoCorto: ladoCorto).split(' ').last;
  return 'Glaux (${n == 'PC' ? n : n[0].toUpperCase() + n.substring(1)})';
}

/// Algo ha ido mal, con un motivo que se puede enseñar tal cual.
class ErrorEco implements Exception {
  const ErrorEco(this.motivo);
  final String motivo;

  @override
  String toString() => motivo;
}

/// Un aparato o programa de la casa.
class AparatoEco {
  const AparatoEco({required this.usuario, required this.tipo, required this.nombre, this.vistoEn});

  final String usuario;

  /// glaux, elysium, nemeus, ethia, movil (Elysium Móvil), bloqueador, launcher, jarvis u otro, y los
  /// nombres de antes (lucero, cristal, gym, kosmia) en aparatos aún sin actualizar.
  final String tipo;
  final String nombre;
  final DateTime? vistoEn;

  static AparatoEco deJson(Map<String, dynamic> j) => AparatoEco(
        usuario: j['usuario'] as String,
        tipo: j['tipo'] as String,
        nombre: j['nombre'] as String,
        vistoEn: j['visto_en'] == null ? null : DateTime.parse(j['visto_en'] as String).toLocal(),
      );

  /// "Glaux", "Elysium, en el PC", "Ethia"... Los tipos viejos ('lucero', 'cristal', 'gym') son de
  /// aparatos aún sin actualizar: son las mismas apps.
  String get queEs => switch (tipo) {
        'glaux' || 'lucero' => 'Glaux',
        'elysium' || 'cristal' => 'Elysium, en el PC',
        'movil' => 'Elysium, en el móvil',
        'bloqueador' => 'Bloqueador',
        'launcher' => 'Launcher del móvil',
        'jarvis' => 'Jarvis',
        'nemeus' || 'gym' => 'Nemeus',
        'ethia' || 'kosmia' => 'Ethia',
        _ => 'Otra app',
      };

  IconData get icono => switch (tipo) {
        'glaux' || 'lucero' => Symbols.dark_mode_rounded,
        'elysium' || 'cristal' => Symbols.desktop_windows_rounded,
        'movil' => Symbols.smartphone_rounded,
        'bloqueador' => Symbols.block_rounded,
        'launcher' => Symbols.home_rounded,
        'jarvis' => Symbols.graphic_eq_rounded,
        'nemeus' || 'gym' => Symbols.fitness_center_rounded,
        'ethia' || 'kosmia' => Symbols.event_repeat_rounded,
        _ => Symbols.apps_rounded,
      };
}

/// Cómo está este aparato en la casa (lo que contesta eco_hola).
class EstadoEco {
  const EstadoEco({required this.conectado, this.casa, this.yo, this.tipo, this.soyPrincipal = false});

  static const desconectado = EstadoEco(conectado: false);

  final bool conectado;
  final String? casa;
  final String? yo;

  /// El tipo con el que está apuntado este aparato: 'glaux' o, si se unió con una versión de antes
  /// del cambio de nombre, 'lucero' (entonces se cambia una vez con eco_cambiar_tipo).
  final String? tipo;

  /// ¿Es el Glaux cuyos datos mandan (el que publica el resumen)?
  final bool soyPrincipal;

  static EstadoEco deJson(Map<String, dynamic> j) => j['conectado'] != true
      ? desconectado
      : EstadoEco(
          conectado: true,
          casa: j['casa'] as String?,
          yo: j['yo'] as String?,
          tipo: j['tipo'] as String?,
          soyPrincipal: j['soyPrincipal'] == true,
        );
}

/// Un código para unir otro aparato (vale 10 minutos y una sola vez).
class CodigoEco {
  const CodigoEco(this.codigo, this.caducaEn);

  final String codigo;
  final DateTime caducaEn;

  /// "ABCD 2345" (más fácil de leer y de copiar a mano).
  String get legible => codigo.length == 8 ? '${codigo.substring(0, 4)} ${codigo.substring(4)}' : codigo;
}

/// Una orden o un aviso de otro aparato.
class EventoEco {
  const EventoEco({
    required this.id,
    required this.tipo,
    required this.datos,
    required this.creadoEn,
    this.origen = 'otro',
    this.aparato = '',
    this.para = tipoGlaux,
    this.hechoEn,
  });

  final int id;

  /// habito.hecho, tarea.nueva, estudio.castigo...
  final String tipo;
  final Map<String, Object?> datos;
  final DateTime creadoEn;

  /// Tipo y nombre del aparato que lo mandó.
  final String origen;
  final String aparato;
  final String para;
  final DateTime? hechoEn;

  static EventoEco deJson(Map<String, dynamic> j) => EventoEco(
        id: (j['id'] as num).toInt(),
        tipo: j['tipo'] as String,
        datos: (j['datos'] as Map? ?? const {}).cast<String, Object?>(),
        creadoEn: DateTime.parse(j['creado_en'] as String).toLocal(),
        origen: j['origen'] as String? ?? 'otro',
        aparato: j['aparato'] as String? ?? '',
        para: j['para'] as String? ?? tipoGlaux,
        hechoEn: j['hecho_en'] == null ? null : DateTime.parse(j['hecho_en'] as String).toLocal(),
      );
}
