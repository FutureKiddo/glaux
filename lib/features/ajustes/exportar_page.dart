// Ajustes › Exportar e importar: elegir qué partes sacar a un archivo (hábitos, horario,
// extraescolares…) y traer las de un archivo sin borrar nada de lo tuyo. Sirve para pasar
// tu rutina a otro móvil, a la tablet o a un amigo, y para los hábitos de Kosmia.
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/glaux.dart';
import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../../core/sonidos_ui.dart';
import '../../datos/copia_seguridad.dart';
import '../../datos/partes.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'ajustes_page.dart' show recargarAjustesGuardados;

class ExportarPage extends ConsumerStatefulWidget {
  const ExportarPage({super.key});

  @override
  ConsumerState<ExportarPage> createState() => _ExportarPageState();
}

class _ExportarPageState extends ConsumerState<ExportarPage> {
  final _sacar = <Parte>{Parte.habitos};
  var _ocupado = false;

  void _aviso(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _exportar() async {
    if (_sacar.isEmpty) return;
    setState(() => _ocupado = true);
    try {
      final ahora = ref.read(ahoraProvider);
      final texto = await Partes.exportarTexto(ref.read(baseDatosProvider), ref.read(preferenciasProvider), _sacar, ahora: ahora);
      final destino = await FilePicker.saveFile(
        dialogTitle: 'Guardar lo exportado',
        fileName: Partes.nombreArchivo(_sacar, ahora),
        bytes: utf8.encode(texto),
        mimeType: 'application/json',
      );
      if (destino == null) return;
      ref.sonar(SonidoUi.terminar);
      _aviso('Exportado. Ábrelo en otro móvil con «Importar» (o en Kosmia, si son hábitos).');
    } on Object catch (e) {
      ref.sonar(SonidoUi.error);
      _aviso('No se ha podido exportar ($e)');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _importar() async {
    setState(() => _ocupado = true);
    try {
      final archivos = await FilePicker.pickFiles(dialogTitle: 'Elige lo que quieres importar');
      if (archivos.isEmpty || !mounted) return;
      final texto = utf8.decode(await archivos.first.readAsBytes(), allowMalformed: true);
      final Paquete paquete;
      try {
        paquete = Partes.leer(texto);
      } on CopiaInvalida catch (e) {
        ref.sonar(SonidoUi.error);
        _aviso(e.motivo);
        return;
      }
      if (paquete.partes.isEmpty) {
        _aviso('Ese archivo está vacío.');
        return;
      }
      if (!mounted) return;
      final partes = await elegirPartesAImportar(context, paquete);
      if (partes == null || partes.isEmpty) return;
      final r = await Partes.importar(ref.read(baseDatosProvider), ref.read(preferenciasProvider), paquete, partes, ahora: ref.read(ahoraProvider));
      if (partes.contains(Parte.horario)) recargarAjustesGuardados(ref);
      ref.sonar(SonidoUi.terminar);
      _aviso('Importado: ${r.descripcion}.');
    } on Object catch (e) {
      ref.sonar(SonidoUi.error);
      _aviso('No se ha podido importar ($e)');
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return PaginaG(
      abajo: PildoraG(
        texto: _sacar.isEmpty ? 'Elige qué exportar' : 'Exportar ${_sacar.length == Parte.values.length ? 'todo' : _sacar.length == 1 ? _sacar.single.nombre.toLowerCase() : '${_sacar.length} partes'}',
        icono: Symbols.ios_share_rounded,
        alTocar: _ocupado || _sacar.isEmpty ? null : _exportar,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        children: escalonar([
          Text('Exportar e importar', style: tituloG(context, 38)),
          const SizedBox(height: 6),
          Text(
            'Saca a un archivo solo lo que quieras y tráelo a otro móvil, a la tablet o a Kosmia. '
            'Importar no borra nada: se suma a lo tuyo y lo que se llama igual se actualiza.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 20),
          const EtiquetaG('Qué exportar'),
          const SizedBox(height: 8),
          PanelG(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final p in Parte.values)
                  _FilaParte(
                    parte: p,
                    elegida: _sacar.contains(p),
                    alCambiar: (si) => setState(() => si ? _sacar.add(p) : _sacar.remove(p)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const EtiquetaG('Traer de un archivo'),
          const SizedBox(height: 8),
          PanelG(
            alTocar: _ocupado ? null : _importar,
            etiqueta: 'Importar un archivo',
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Icon(Symbols.download_rounded, color: c.acento),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Importar', style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(
                        'Lo exportado aquí, una copia de seguridad entera (eliges qué partes) o los hábitos de Kosmia.',
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                      ),
                    ],
                  ),
                ),
                Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
              ],
            ),
          ),
          if (_ocupado) ...[const SizedBox(height: 24), const Center(child: CircularProgressIndicator())],
        ]),
      ),
    );
  }
}

class _FilaParte extends StatelessWidget {
  const _FilaParte({required this.parte, required this.elegida, required this.alCambiar, this.cuantos});
  final Parte parte;
  final bool elegida;
  final ValueChanged<bool> alCambiar;

  /// «12 hábitos» al importar.
  final String? cuantos;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return InkWell(
      onTap: () => alCambiar(!elegida),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(parte.nombre, style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 15.5)),
                  Text(cuantos ?? parte.detalle, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            CasillaG(hecho: elegida, alCambiar: alCambiar, etiqueta: parte.nombre),
          ],
        ),
      ),
    );
  }
}

/// La hoja para elegir qué partes de [paquete] traer (todas marcadas al abrir).
Future<Set<Parte>?> elegirPartesAImportar(BuildContext context, Paquete paquete) => showModalBottomSheet<Set<Parte>>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: context.colores.superficie,
  builder: (_) => _HojaImportar(paquete: paquete),
);

class _HojaImportar extends ConsumerStatefulWidget {
  const _HojaImportar({required this.paquete});
  final Paquete paquete;

  @override
  ConsumerState<_HojaImportar> createState() => _HojaImportarState();
}

class _HojaImportarState extends ConsumerState<_HojaImportar> {
  late final _elegidas = {...widget.paquete.partes};

  @override
  Widget build(BuildContext context) {
    final p = widget.paquete;
    final c = context.colores;
    final partes = [for (final x in Parte.values) if (p.partes.contains(x)) x];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(p.deKosmia ? 'Hábitos de Kosmia' : 'Qué traer', style: tituloG(context, 30)),
            const SizedBox(height: 4),
            Text(
              'Se suma a lo tuyo: lo que se llama igual que algo que ya tienes se actualiza.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 14),
            PanelG(
              color: c.superficie2,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final x in partes)
                    _FilaParte(
                      parte: x,
                      elegida: _elegidas.contains(x),
                      cuantos: p.describir(x),
                      alCambiar: (si) => setState(() => si ? _elegidas.add(x) : _elegidas.remove(x)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PildoraG(
              texto: _elegidas.isEmpty ? 'Elige algo' : 'Importar',
              icono: Symbols.download_rounded,
              sonido: null,
              alTocar: _elegidas.isEmpty ? null : () => Navigator.of(context).pop(_elegidas),
            ),
          ],
        ),
      ),
    );
  }
}
