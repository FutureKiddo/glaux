// Compartir el horario:
//  - Como imagen (para fondo de pantalla o para mandarla).
//  - Con un código QR que un compañero escanea con su Lucero para copiarlo.
import 'dart:convert';
import 'dart:io' show gzip;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../comunes/captura.dart';
import '../../comunes/componentes.dart';
import '../../core/compartir.dart';
import '../../core/formato.dart';
import '../../datos/base_datos.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../examenes/analizador_recordatorios.dart' show normalizar;
import '../perfil/perfil_provider.dart';
import 'horario_provider.dart';
import 'jornada.dart';
import 'modelos.dart';

const _prefijo = 'LUCERO-HORARIO:';
const _nombresDias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// Un horario recibido por QR.
class HorarioCompartido {
  const HorarioCompartido({required this.de, required this.asignaturas, required this.clases, required this.jornada});

  final String? de;
  final List<Asignatura> asignaturas;

  /// (día, franja, id de asignatura del QR, aula)
  final List<(int, int, String, String?)> clases;
  final Jornada jornada;
}

/// El horario en texto corto (JSON comprimido) para el QR.
String codificarHorario({required Horario horario, required List<FilaClase> filas, String? nombre}) {
  final usadas = {for (final f in filas) f.asignaturaId};
  final asignaturas = horario.asignaturas.where((a) => usadas.contains(a.id)).toList();
  final indice = {for (final (i, a) in asignaturas.indexed) a.id: i};
  final datos = {
    'v': 1,
    'n': ?nombre,
    'a': [for (final a in asignaturas) [a.nombre, a.colorId]],
    'c': [
      for (final f in filas)
        if (indice[f.asignaturaId] != null) [f.diaSemana, f.franja, indice[f.asignaturaId], f.aula ?? ''],
    ],
    'j': jsonDecode(horario.jornada.toJson()),
  };
  return _prefijo + base64Url.encode(gzip.encode(utf8.encode(jsonEncode(datos))));
}

/// null si el texto no es un horario de Lucero.
HorarioCompartido? decodificarHorario(String texto) {
  if (!texto.startsWith(_prefijo)) return null;
  try {
    final j = jsonDecode(utf8.decode(gzip.decode(base64Url.decode(texto.substring(_prefijo.length))))) as Map<String, dynamic>;
    final asignaturas = [
      for (final (i, a) in (j['a'] as List).indexed)
        Asignatura(id: '$i', nombre: (a as List)[0] as String, colorId: a[1] as String),
    ];
    return HorarioCompartido(
      de: j['n'] as String?,
      asignaturas: asignaturas,
      clases: [
        for (final c in j['c'] as List)
          ((c as List)[0] as int, c[1] as int, '${c[2]}', (c[3] as String).isEmpty ? null : c[3] as String),
      ],
      jornada: Jornada.fromJson(jsonEncode(j['j'])),
    );
  } on Object {
    return null;
  }
}

/// Pone el horario recibido en lugar del tuyo. Las asignaturas que ya tienes
/// (mismo nombre) se reutilizan, así no pierdes sus notas ni sus tareas.
Future<void> importarHorario(BaseDatos db, HorarioCompartido h) => db.transaction(() async {
      final existentes = await (db.select(db.asignaturas)..where((a) => a.borrado.equals(false))).get();
      final porNombre = {for (final a in existentes) normalizar(a.nombre).trim(): a.id};
      final ids = <String, String>{};
      var orden = existentes.length;
      for (final a in h.asignaturas) {
        final ya = porNombre[normalizar(a.nombre).trim()];
        if (ya != null) {
          ids[a.id] = ya;
          continue;
        }
        final id = nuevoId();
        await db.into(db.asignaturas).insert(AsignaturasCompanion.insert(
              id: id,
              nombre: a.nombre,
              colorId: a.colorId,
              orden: Value(orden++),
            ));
        ids[a.id] = id;
      }
      await (db.update(db.clases)..where((c) => c.borrado.equals(false)))
          .write(ClasesCompanion(borrado: const Value(true), actualizadoEn: Value(DateTime.now())));
      for (final (dia, franja, asignatura, aula) in h.clases) {
        final id = ids[asignatura];
        if (id == null) continue;
        await db.into(db.clases).insert(ClasesCompanion.insert(
              id: nuevoId(),
              asignaturaId: id,
              diaSemana: dia,
              franja: franja,
              aula: Value(aula),
            ));
      }
    });

// =================== Pasar por QR ===================

/// Semana › ⋮ › Pasar mi horario: el QR para que lo escanee un compañero.
class QrHorarioPage extends ConsumerWidget {
  const QrHorarioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final filas = ref.watch(filasClasesProvider).value ?? const <FilaClase>[];
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final datos = codificarHorario(horario: horario, filas: filas, nombre: nombre.isEmpty ? null : nombre);

    return Scaffold(
      appBar: AppBar(title: const Text('Pasar mi horario')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Tu compañero abre Glaux › Semana › ⋮ › «Recibir un horario» y escanea este código. '
            'Le llegan tus clases, asignaturas y horas (no tus notas ni tus tareas).',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 20),
          if (filas.isEmpty)
            Text('Primero pon tus clases en el horario.', style: context.textos.bodyLarge)
          else
            Center(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFFFBFAF7), borderRadius: BorderRadius.circular(Radios.tarjetaGrande)),
                child: QrImageView(
                  data: datos,
                  size: 280,
                  backgroundColor: const Color(0xFFFBFAF7),
                  eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: Color(0xFF221F2A)),
                  dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: Color(0xFF221F2A)),
                  semanticsLabel: 'Código QR con tu horario',
                ),
              ),
            ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${cuantos(horario.asignaturas.length, 'asignatura')} · ${cuantos(filas.length, 'clase')}',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ),
        ],
      ),
    );
  }
}

/// Semana › ⋮ › Recibir un horario: escanear el QR de un compañero.
class EscanearHorarioPage extends ConsumerStatefulWidget {
  const EscanearHorarioPage({super.key});

  @override
  ConsumerState<EscanearHorarioPage> createState() => _EscanearHorarioPageState();
}

class _EscanearHorarioPageState extends ConsumerState<EscanearHorarioPage> {
  final _control = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  var _procesando = false;

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  Future<void> _detectado(BarcodeCapture captura) async {
    if (_procesando) return;
    final texto = captura.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (texto == null) return;
    final h = decodificarHorario(texto);
    if (h == null) return;
    _procesando = true;
    await _control.stop();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Symbols.calendar_month_rounded),
        title: Text(h.de == null ? '¿Usar este horario?' : '¿Usar el horario de ${h.de}?'),
        content: Text(
          '${cuantos(h.asignaturas.length, 'asignatura')} y ${cuantos(h.clases.length, 'clase')}, con sus horas.\n\n'
          'Sustituye tus clases y tus horas. Tus notas, tareas y temas se quedan '
          '(las asignaturas que se llamen igual se mantienen).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Usarlo')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await importarHorario(ref.read(baseDatosProvider), h);
        ref.read(jornadaProvider.notifier).cambiar(h.jornada);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('¡Horario copiado!')));
          Navigator.of(context).pop();
        }
        return;
      } on Object catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se ha podido copiar el horario ($e)')));
        }
      }
    }
    if (!mounted) return;
    _procesando = false;
    await _control.start();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Scaffold(
      appBar: AppBar(title: const Text('Recibir un horario')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Text(
              'Apunta con la cámara al código QR de tu compañero (Semana › ⋮ › «Pasar mi horario» en su Glaux).',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radios.tarjetaGrande),
                child: MobileScanner(controller: _control, onDetect: _detectado),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =================== Como imagen ===================

/// Semana › ⋮ › Horario como imagen.
class ImagenHorarioPage extends ConsumerStatefulWidget {
  const ImagenHorarioPage({super.key});

  @override
  ConsumerState<ImagenHorarioPage> createState() => _ImagenHorarioPageState();
}

class _ImagenHorarioPageState extends ConsumerState<ImagenHorarioPage> {
  final _clave = GlobalKey();
  var _fondo = true;
  var _ocupado = false;

  Future<void> _imagen({required bool guardar}) async {
    setState(() => _ocupado = true);
    final mensajero = ScaffoldMessenger.of(context);
    // Antes de esperar: si se sale de la pantalla mientras se hace la imagen, ref ya no vale.
    final compartir = ref.read(compartirProvider);
    try {
      final png = await capturarImagen(_clave);
      if (png == null) return;
      if (guardar) {
        final ok = await compartir.guardarImagen(png, nombre: 'horario-glaux.png');
        mensajero.showSnackBar(SnackBar(
          content: Text(ok
              ? 'Guardado en Imágenes › Glaux. Para ponerlo de fondo: Galería › ⋮ › Establecer como fondo.'
              : 'No se ha podido guardar. Prueba con Compartir.'),
        ));
      } else {
        await compartir.compartirImagen(png, nombre: 'horario-glaux.png', titulo: 'Mandar el horario');
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));

    return Scaffold(
      appBar: AppBar(title: const Text('Horario como imagen')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _fondo,
            onChanged: (v) => setState(() => _fondo = v),
            title: const Text('Para fondo de pantalla'),
            subtitle: const Text('Alto, con espacio arriba para el reloj'),
          ),
          const SizedBox(height: 8),
          Center(
            child: FittedBox(
              child: RepaintBoundary(
                key: _clave,
                child: _ImagenHorario(horario: horario, nombre: nombre, fondo: _fondo),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ocupado ? null : () => _imagen(guardar: true),
                  icon: const Icon(Symbols.download_rounded),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Guardar')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _ocupado ? null : () => _imagen(guardar: false),
                  icon: const Icon(Symbols.share_rounded),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Compartir')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Usa tus colores y tu tema (claro u oscuro) de ahora.',
            textAlign: TextAlign.center,
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// El horario dibujado para la imagen (360 de ancho: ×3 = 1080 px).
class _ImagenHorario extends StatelessWidget {
  const _ImagenHorario({required this.horario, required this.nombre, required this.fondo});

  final Horario horario;
  final String nombre;
  final bool fondo;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final dias = horario.jornada.diasLectivos.toList()..sort();
    final franjas = horario.jornada.franjas();
    final clasesPorDia = {for (final d in dias) d: horario.clases.where((x) => x.diaSemana == d).toList()};
    final especiales = dias.where(horario.jornada.esEspecial).toList();

    final tabla = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: 40),
            for (final d in dias)
              Expanded(
                child: Center(
                  child: Text(_letras[d - 1], style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (final f in franjas)
          if (f.esRecreo)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  SizedBox(width: 40, child: Text(hora(f.inicio), style: context.textos.labelSmall!.copyWith(color: c.textoSecundario))),
                  Expanded(
                    child: Container(
                      height: 14,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(7)),
                      child: Text('Recreo', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontSize: 9)),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(width: 40, child: Text(hora(f.inicio), style: context.textos.labelSmall!.copyWith(color: c.textoSecundario))),
                  for (final d in dias)
                    Expanded(
                      child: Builder(builder: (context) {
                        final clase = clasesPorDia[d]!.where((x) => x.franja == f.clase).firstOrNull;
                        final a = clase == null ? null : horario.asignatura(clase.asignaturaId);
                        final colores = a == null ? null : c.asignatura(a.colorId);
                        return Container(
                          height: 46,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colores?.fondo ?? c.superficie2.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: a == null
                              ? null
                              // En una línea; si no cabe, se hace un poco más pequeño.
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    nombreCorto(a.nombre),
                                    maxLines: 1,
                                    textAlign: TextAlign.center,
                                    style: context.textos.labelSmall!.copyWith(
                                      color: colores!.texto,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                        );
                      }),
                    ),
                ],
              ),
            ),
        if (especiales.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Horas de un día normal (${especiales.map((d) => _nombresDias[d - 1].toLowerCase()).join(', ')}: horario especial).',
            style: context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontSize: 9),
          ),
        ],
      ],
    );

    return Container(
      width: 360,
      height: fondo ? 780 : null,
      color: c.fondo,
      padding: EdgeInsets.fromLTRB(16, fondo ? 210 : 20, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(nombre.isEmpty ? 'Mi horario' : 'Horario de $nombre', style: context.textos.titleLarge),
          const SizedBox(height: 12),
          Tarjeta(padding: const EdgeInsets.fromLTRB(10, 12, 10, 12), child: tabla),
        ],
      ),
    );
  }
}

/// Nombre corto para las casillas pequeñas: "Matemáticas II" → "Mates II".
String nombreCorto(String nombre) {
  const atajos = {
    'matematicas': 'Mates',
    'tecnologia': 'Tecno',
    'educacion fisica': 'Ed. Física',
    'fisica y quimica': 'FyQ',
    'lengua': 'Lengua',
    'historia de la filosofia': 'H.ª Filosofía',
    'historia': 'Historia',
    'dibujo tecnico': 'Dibujo T.',
    'biologia': 'Biología',
    'geografia': 'Geografía',
    'economia': 'Economía',
    'latin': 'Latín',
    'griego': 'Griego',
    'literatura universal': 'Lit. Univ.',
    'quimica': 'Química',
    'fisica': 'Física',
    'filosofia': 'Filosofía',
    'ingles': 'Inglés',
    'frances': 'Francés',
    'aleman': 'Alemán',
  };
  final romano = RegExp(r'\s(I{1,3}|IV)$').firstMatch(nombre.trim())?.group(1);
  final n = normalizar(nombre).trim();
  for (final e in atajos.entries) {
    if (n.startsWith(e.key)) return romano == null ? e.value : '${e.value} $romano';
  }
  if (nombre.length <= 11) return nombre;
  final primera = nombre.trim().split(RegExp(r'\s+')).first;
  return romano == null ? primera : '$primera $romano';
}

