import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/icono_app.dart';
import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../../datos/copia_seguridad.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'ajustes_page.dart';
import '../../datos/copia_automatica.dart';
import '../../core/plataforma.dart';

const _claveUltima = 'copia.ultima';

/// "14 oct 2026, 18:30"
String _cuando(DateTime d) => '${fechaCorta(d)} ${d.year}, ${hora(d.hour * 60 + d.minute)}';

/// Ajustes → Copia de seguridad: guardar todo en un archivo y recuperarlo.
class CopiaPage extends ConsumerStatefulWidget {
  const CopiaPage({super.key, this.desdeBienvenida = false});

  /// Abierta desde la bienvenida de un móvil nuevo: solo recuperar.
  final bool desdeBienvenida;

  @override
  ConsumerState<CopiaPage> createState() => _CopiaPageState();
}

class _CopiaPageState extends ConsumerState<CopiaPage> {
  var _ocupado = false;

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _guardar() async {
    setState(() => _ocupado = true);
    try {
      final prefs = ref.read(preferenciasProvider);
      final texto = await CopiaSeguridad.exportarTexto(ref.read(baseDatosProvider), prefs);
      final ahora = ref.read(ahoraProvider);
      final destino = await FilePicker.saveFile(
        dialogTitle: 'Guardar copia de Glaux',
        fileName: 'glaux-copia-${DateFormat('yyyy-MM-dd').format(ahora)}.json',
        bytes: utf8.encode(texto),
        mimeType: 'application/json',
      );
      if (destino == null) return; // Se ha cancelado.
      await prefs.setString(_claveUltima, ahora.toIso8601String());
      _aviso('Copia guardada. Guárdala en un sitio seguro (Drive, el PC...)');
    } on Object catch (e) {
      _aviso('No se ha podido guardar la copia ($e)');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _recuperar() async {
    setState(() => _ocupado = true);
    try {
      final archivos = await FilePicker.pickFiles(dialogTitle: 'Elige la copia de Glaux');
      if (archivos.isEmpty || !mounted) return;
      final texto = utf8.decode(await archivos.first.readAsBytes(), allowMalformed: true);
      final ResumenCopia info;
      try {
        info = CopiaSeguridad.revisar(texto);
      } on CopiaInvalida catch (e) {
        _aviso(e.motivo);
        return;
      }
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Symbols.settings_backup_restore_rounded),
          title: const Text('¿Recuperar esta copia?'),
          content: Text(
            [
              if (info.fecha != null)
                'Copia del ${_cuando(info.fecha!.toLocal())}'
                    '${info.nombre == null ? '' : ', de ${info.nombre}'}.',
              '${info.descripcion}.',
              '',
              'Todo lo que hay ahora en la app se cambiará por lo de la copia.',
            ].join('\n'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Recuperar')),
          ],
        ),
      );
      if (ok != true) return;
      await CopiaSeguridad.importar(ref.read(baseDatosProvider), ref.read(preferenciasProvider), texto);
      // Los ajustes han cambiado: que se vuelvan a leer (colores, tema, horario...).
      recargarAjustesGuardados(ref);
      ServicioIcono.actualizarPronto();
      _aviso('¡Copia recuperada! ${info.descripcion}.');
      if (widget.desdeBienvenida && mounted) Navigator.of(context).pop();
    } on Object catch (e) {
      _aviso('No se ha podido recuperar la copia ($e)');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final ultima = DateTime.tryParse(ref.watch(preferenciasProvider).getString(_claveUltima) ?? '');
    final hoy = soloFecha(ref.watch(ahoraProvider));

    return Scaffold(
      appBar: AppBar(title: Text(widget.desdeBienvenida ? 'Recuperar una copia' : 'Copia de seguridad')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (widget.desdeBienvenida) ...[
            Text(
              '¿Tenías Glaux en otro móvil? Elige el archivo de copia que guardaste '
              '(glaux-copia-….json, o lucero-copia-….json si es de antes) y lo tendrás todo como estaba: tu nombre, horario, '
              'notas, hábitos, colores...',
              style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 24),
          ] else ...[
            Tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Symbols.cloud_off_rounded, color: c.acentoTexto, size: 32),
                  const SizedBox(height: 12),
                  Text('Tus datos solo están en este móvil', style: context.textos.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Si lo pierdes, cambias de móvil o desinstalas la app, se van con él. '
                    'Guarda de vez en cuando una copia en un archivo y llévatela a Drive, '
                    'al PC o mándatela por WhatsApp.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Incluye tu horario, tareas y exámenes, notas, hábitos, '
                    'lo que has estudiado y tus ajustes.',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _ocupado ? null : _guardar,
                icon: const Icon(Symbols.save_rounded),
                label: const Text('Guardar una copia'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                ultima == null
                    ? 'Todavía no has guardado ninguna copia'
                    : 'Última copia: ${cuandoEs(diasEntre(hoy, soloFecha(ultima)))}',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
              ),
            ),
            const SizedBox(height: 20),
            _CopiaAutomatica(hoy: hoy),
            const SizedBox(height: 24),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _ocupado ? null : _recuperar,
              icon: const Icon(Symbols.settings_backup_restore_rounded),
              label: const Text('Recuperar una copia'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Elige el archivo .json que guardaste (las automáticas están en $dondeCopiasAutomaticas). '
            'Antes de cambiar nada te diré de qué día es y qué tiene.',
            textAlign: TextAlign.center,
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          if (_ocupado) ...[const SizedBox(height: 24), const Center(child: CircularProgressIndicator())],
        ],
      ),
    );
  }
}

/// Interruptor de la copia automática semanal (en Descargas › Glaux).
class _CopiaAutomatica extends ConsumerWidget {
  const _CopiaAutomatica({required this.hoy});

  final DateTime hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activa = ref.watch(copiaAutomaticaProvider);
    final ultima = DateTime.tryParse(ref.watch(preferenciasProvider).getString(claveUltimaAutomatica) ?? '');
    final cuando = ultima == null ? 'todavía no se ha hecho' : 'la última, ${cuandoEs(diasEntre(hoy, soloFecha(ultima)))}';
    return Tarjeta(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SwitchListTile(
        secondary: const Icon(Symbols.event_repeat_rounded),
        title: const Text('Copia automática cada semana'),
        subtitle: Text(
          activa
              ? 'En $dondeCopiasAutomaticas (las $copiasGuardadas últimas)'
                  '${esIOS ? '' : ', a salvo aunque desinstales la app'}. '
                  '${capitalizar(cuando)}.'
              : 'Desactivada: acuérdate de guardar copias a mano.',
        ),
        value: activa,
        onChanged: ref.read(copiaAutomaticaProvider.notifier).cambiar,
      ),
    );
  }
}
