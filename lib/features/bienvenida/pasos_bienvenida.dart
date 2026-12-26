// Textos de la bienvenida / guía. Cambia o añade pasos aquí.
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../config/app_info.dart';

/// Qué color usa el icono grande de cada paso.
enum ColorPaso { acento, clases, media, examenes }

class PasoBienvenida {
  const PasoBienvenida({
    required this.icono,
    required this.color,
    required this.titulo,
    required this.texto,
    this.pasos = const [],
  });

  final IconData icono;
  final ColorPaso color;
  final String titulo;
  final String texto;

  /// Mini tutorial: instrucciones numeradas.
  final List<String> pasos;
}

const List<PasoBienvenida> pasosBienvenida = [
  PasoBienvenida(
    icono: Symbols.nights_stay_rounded,
    color: ColorPaso.acento,
    titulo: 'Te doy la bienvenida a $kNombreApp',
    texto: 'Tu agenda del insti en el bolsillo: clases, exámenes, apuntes y notas en un '
        'mismo sitio, con un diseño tranquilo para estudiar también de noche.\n\n'
        'Te enseño en un minuto todo lo que puedes hacer.',
  ),
  PasoBienvenida(
    icono: Symbols.today_rounded,
    color: ColorPaso.clases,
    titulo: 'Hoy, de un vistazo',
    texto: 'El inicio, Hoy, cambia según la hora del día.',
    pasos: [
      'De día ves la clase en la que estás, el aula, hasta qué hora y las siguientes.',
      'Al anochecer (a las 20:00 o a la hora que elijas) la app se vuelve oscura y te dice qué repasar y con qué clase empiezas mañana.',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.calendar_month_rounded,
    color: ColorPaso.examenes,
    titulo: 'Tu horario y tus exámenes',
    texto: 'Apunta tu semana una vez y la app se encarga del resto.',
    pasos: [
      'En Semana (abajo, en Hoy), crea tus asignaturas y elige un color para cada una.',
      'Añade tus clases con su hora y su aula, los recreos y los días sin clase.',
      'Apunta exámenes y entregas: verás cuántos días faltan (también para la EBAU).',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.school_rounded,
    color: ColorPaso.media,
    titulo: 'Tus notas y tu media',
    texto: 'Olvídate de hacer cuentas con la calculadora.',
    pasos: [
      'En Apuntes › Notas, añade cada nota con su peso (por ejemplo, un examen que vale el 60 %).',
      'Fija la media que quieres conseguir.',
      'La app te dice qué nota necesitas para llegar a ella.',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.timer_rounded,
    color: ColorPaso.acento,
    titulo: 'Concentración',
    texto: 'Estudia por bloques, con sus descansos.',
    pasos: [
      'Abre el menú › «Estudiar» y elige la asignatura: el tiempo cuenta para ella.',
      'Recibirás avisos de exámenes y entregas.',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.menu_book_rounded,
    color: ColorPaso.clases,
    titulo: 'Apuntes y repasos',
    texto: 'Todo lo de estudiar, en Apuntes.',
    pasos: [
      'Organiza tus apuntes por asignatura, bloque y tema, con sus PDF y fotos.',
      'Busca una palabra dentro de todos tus PDF.',
      'Marca un tema como estudiado y te avisará cuando toque repasarlo.',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.widgets_rounded,
    color: ColorPaso.clases,
    titulo: 'Widgets en tu pantalla de inicio',
    texto: 'Mira tu día sin abrir la app.',
    pasos: [
      'Mantén pulsado un hueco libre de la pantalla de inicio del móvil.',
      'Toca «Widgets» y busca $kNombreApp.',
      'Elige Hoy, Tareas, el Tiempo o la Alarma.',
    ],
  ),
  PasoBienvenida(
    icono: Symbols.lock_rounded,
    color: ColorPaso.media,
    titulo: 'Todo se queda en tu móvil',
    texto: 'No necesitas cuenta ni internet.',
    pasos: [
      'Tus datos se guardan solo en este dispositivo: nadie más puede verlos.',
      'En Ajustes eliges tus colores, a qué hora amanece y anochece, y haces copias de seguridad.',
      'Puedes volver a ver esta guía cuando quieras desde Ajustes.',
    ],
  ),
];
