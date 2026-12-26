// "¿Dónde lo guardo?": elegir una asignatura, una carpeta o un tema,
// entrando por las carpetas como en el explorador.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../horario/horario_provider.dart';
import 'apuntes_provider.dart';
import 'modelos.dart';
import '../../comunes/dialogo_texto.dart';

/// Pregunta dónde va algo. null si se cancela.
///  - [permitirPorOrdenar]: se puede dejar en "Por ordenar" (sin asignatura).
///  - [soloCarpetas]: no se puede elegir un tema (para mover temas y carpetas).
///  - [asignaturaFija]: solo dentro de esa asignatura.
///  - [excluir]: carpetas en las que no se puede entrar (una carpeta no va dentro de sí misma).
Future<Sitio?> elegirSitio(
  BuildContext context, {
  required String titulo,
  bool permitirPorOrdenar = false,
  bool soloCarpetas = false,
  String? asignaturaFija,
  Set<String> excluir = const {},
}) =>
    Navigator.of(context).push<Sitio>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _ElegirSitioPage(
        titulo: titulo,
        permitirPorOrdenar: permitirPorOrdenar,
        soloCarpetas: soloCarpetas,
        asignaturaFija: asignaturaFija,
        excluir: excluir,
      ),
    ));

class _ElegirSitioPage extends ConsumerStatefulWidget {
  const _ElegirSitioPage({
    required this.titulo,
    required this.permitirPorOrdenar,
    required this.soloCarpetas,
    required this.asignaturaFija,
    required this.excluir,
  });

  final String titulo;
  final bool permitirPorOrdenar;
  final bool soloCarpetas;
  final String? asignaturaFija;
  final Set<String> excluir;

  @override
  ConsumerState<_ElegirSitioPage> createState() => _ElegirSitioPageState();
}

class _ElegirSitioPageState extends ConsumerState<_ElegirSitioPage> {
  late String? _asignatura = widget.asignaturaFija;
  String? _carpeta;

  void _subir() {
    final arbol = ref.read(arbolApuntesProvider);
    setState(() {
      if (_carpeta != null) {
        _carpeta = arbol.carpeta(_carpeta)?.padreId;
      } else if (widget.asignaturaFija == null) {
        _asignatura = null;
      }
    });
  }

  bool get _enRaiz => _asignatura == null || (widget.asignaturaFija != null && _carpeta == null);

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final arbol = ref.watch(arbolApuntesProvider);
    final asignatura = _asignatura == null ? null : horario.asignatura(_asignatura!);
    final ruta = arbol.ruta(_carpeta);

    return PopScope(
      canPop: _enRaiz,
      onPopInvokedWithResult: (hecho, _) {
        if (!hecho) _subir();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: _enRaiz ? 'Cancelar' : 'Atrás',
            icon: Icon(_enRaiz ? Symbols.close_rounded : Symbols.arrow_back_rounded),
            onPressed: _enRaiz ? () => Navigator.of(context).pop() : _subir,
          ),
          title: Text(widget.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.textos.titleMedium),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (asignatura == null) ...[
              if (widget.permitirPorOrdenar) ...[
                Tarjeta(
                  radio: 18,
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  onTap: () => Navigator.of(context).pop(Sitio.porOrdenar),
                  child: Row(
                    children: [
                      Icon(Symbols.inbox_rounded, color: c.acentoTexto),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Por ordenar', style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                            Text('Lo guardo ya y lo colocas luego',
                                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              const TituloSeccion('Asignaturas'),
              if (horario.asignaturas.isEmpty)
                Text('Todavía no tienes asignaturas: créalas en Semana › Horario.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
              for (final a in horario.asignaturas)
                _Fila(
                  icono: Icon(Symbols.folder_rounded, fill: 1, color: c.asignatura(a.colorId).marca),
                  texto: a.nombre,
                  alTocar: () => setState(() {
                    _asignatura = a.id;
                    _carpeta = null;
                  }),
                ),
            ] else ...[
              // Dónde estamos: Inglés › Bloque 2
              Padding(
                padding: const EdgeInsets.only(bottom: 12, left: 4),
                child: Row(
                  children: [
                    PuntoAsignatura(asignatura.colorId, tamano: 12),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        [asignatura.nombre, for (final x in ruta) x.nombre].join(' › '),
                        style: context.textos.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(Sitio(asignaturaId: _asignatura, carpetaId: _carpeta)),
                icon: const Icon(Symbols.check_rounded),
                label: Text(ruta.isEmpty ? 'Aquí, en ${asignatura.nombre}' : 'Aquí, en ${ruta.last.nombre}'),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final nombre = await pedirTexto(context, titulo: 'Nueva carpeta aquí', boton: 'Crear');
                    if (nombre == null) return;
                    final id = await ref
                        .read(repositorioProvider)
                        .crearCarpeta(asignaturaId: _asignatura!, padreId: _carpeta, nombre: nombre);
                    if (mounted) setState(() => _carpeta = id);
                  },
                  icon: const Icon(Symbols.create_new_folder_rounded),
                  label: const Text('Nueva carpeta aquí'),
                ),
              ),
              const SizedBox(height: 8),
              for (final x in arbol.carpetasEn(_asignatura!, _carpeta))
                if (!widget.excluir.contains(x.id))
                  _Fila(
                    icono: Icon(Symbols.folder_rounded, fill: 1, color: c.asignatura(asignatura.colorId).marca),
                    texto: x.nombre,
                    alTocar: () => setState(() => _carpeta = x.id),
                  ),
              if (!widget.soloCarpetas)
                for (final t in arbol.temasEn(_asignatura!, _carpeta))
                  _Fila(
                    icono: Icon(Symbols.article_rounded, color: c.textoSecundario),
                    texto: t.titulo,
                    detalle: 'Guardar en este tema',
                    flecha: false,
                    alTocar: () => Navigator.of(context)
                        .pop(Sitio(asignaturaId: _asignatura, carpetaId: _carpeta, temaId: t.id)),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.icono, required this.texto, required this.alTocar, this.detalle, this.flecha = true});

  final Widget icono;
  final String texto;
  final String? detalle;
  final bool flecha;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: icono,
      title: Text(texto, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
      subtitle: detalle == null ? null : Text(detalle!, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
      trailing: flecha ? Icon(Symbols.chevron_right_rounded, color: c.textoSecundario) : null,
      onTap: alTocar,
    );
  }
}
