import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../ajustes/copia_page.dart';
import '../perfil/perfil_provider.dart';
import 'pasos_bienvenida.dart';
import '../ajustes/sinc_page.dart';

/// Bienvenida la primera vez que se abre la app (con el nombre al final).
/// Con [soloGuia] = true se abre desde Ajustes y no pide el nombre.
class BienvenidaPage extends ConsumerStatefulWidget {
  const BienvenidaPage({super.key, this.soloGuia = false});

  final bool soloGuia;

  @override
  ConsumerState<BienvenidaPage> createState() => _BienvenidaPageState();
}

class _BienvenidaPageState extends ConsumerState<BienvenidaPage> {
  final _paginas = PageController();
  final _nombre = TextEditingController();
  int _pagina = 0;

  /// Pasos + (solo la primera vez) la página del nombre.
  int get _total => pasosBienvenida.length + (widget.soloGuia ? 0 : 1);
  bool get _esUltima => _pagina == _total - 1;
  bool get _esPaginaNombre => !widget.soloGuia && _esUltima;

  @override
  void initState() {
    super.initState();
    // Redibuja al escribir, para activar o desactivar el botón "Empezar".
    _nombre.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _paginas.dispose();
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _irA(int pagina) => _paginas.animateToPage(
        pagina,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );

  Future<void> _siguiente() async {
    if (!_esUltima) {
      await _irA(_pagina + 1);
    } else if (widget.soloGuia) {
      Navigator.of(context).pop();
    } else if (_nombre.text.trim().isNotEmpty) {
      FocusScope.of(context).unfocus();
      await ref.read(perfilProvider.notifier).completarBienvenida(_nombre.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // Móvil tumbado: menos aire arriba y abajo.
    final bajo = MediaQuery.sizeOf(context).height < 560;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Barra superior: cerrar (guía) o saltar al final (bienvenida).
            SizedBox(
              height: bajo ? 44 : 56,
              child: Row(
                children: [
                  if (widget.soloGuia)
                    IconButton(
                      tooltip: 'Cerrar',
                      icon: const Icon(Symbols.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  const Spacer(),
                  if (!_esUltima && !widget.soloGuia)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: TextButton(
                        onPressed: () => _irA(_total - 1),
                        child: const Text('Saltar'),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _paginas,
                itemCount: _total,
                onPageChanged: (p) => setState(() => _pagina = p),
                itemBuilder: (context, i) => i < pasosBienvenida.length
                    ? _PaginaPaso(pasosBienvenida[i])
                    : _PaginaNombre(control: _nombre, alEnviar: _siguiente),
              ),
            ),
            // Puntos de progreso + botones.
            Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, bajo ? 10 : 20),
              child: Column(
                children: [
                  Semantics(
                    label: 'Paso ${_pagina + 1} de $_total',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _total; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _pagina ? 22 : 8,
                            height: 8,
                            decoration: ShapeDecoration(
                              color: i == _pagina ? c.acentoTexto : c.textoSecundario.withValues(alpha: 0.35),
                              shape: const StadiumBorder(),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: bajo ? 10 : 20),
                  Row(
                    children: [
                      if (_pagina > 0) ...[
                        OutlinedButton(
                          onPressed: () => _irA(_pagina - 1),
                          child: const Text('Atrás'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _esPaginaNombre && _nombre.text.trim().isEmpty ? null : _siguiente,
                          child: Text(switch ((_esUltima, widget.soloGuia)) {
                            (false, _) => 'Siguiente',
                            (true, true) => 'Entendido',
                            (true, false) => 'Empezar',
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icono grande y título. Con poca altura (móvil tumbado), el icono más pequeño y
/// al lado del título, para que lo demás quepa sin tener que desplazarse.
class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.icono, required this.fondo, required this.color, required this.titulo});

  final IconData icono;
  final Color fondo;
  final Color color;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final bajo = MediaQuery.sizeOf(context).height < 560;
    final lado = bajo ? 56.0 : 96.0;
    final caja = Container(
      width: lado,
      height: lado,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(bajo ? Radios.tarjetaPequena : Radios.tarjetaGrande),
      ),
      child: Icon(icono, size: lado / 2, color: color),
    );
    if (bajo) {
      return Row(
        children: [
          caja,
          const SizedBox(width: 16),
          Expanded(child: Text(titulo, style: context.textos.headlineSmall)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        caja,
        const SizedBox(height: 28),
        Text(titulo, style: context.textos.headlineMedium),
      ],
    );
  }
}

/// Una página de la guía: icono grande, título, texto y mini tutorial.
class _PaginaPaso extends StatelessWidget {
  const _PaginaPaso(this.paso);

  final PasoBienvenida paso;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final (fondo, texto) = switch (paso.color) {
      ColorPaso.acento => (c.acento, c.sobreAcento),
      ColorPaso.clases => (c.tarjetaClases.fondo, c.tarjetaClases.texto),
      ColorPaso.media => (c.tarjetaMedia.fondo, c.tarjetaMedia.texto),
      ColorPaso.examenes => (c.tarjetaExamenes.fondo, c.tarjetaExamenes.texto),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        _Cabecera(icono: paso.icono, fondo: fondo, color: texto, titulo: paso.titulo),
        const SizedBox(height: 12),
        Text(paso.texto, style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario)),
        if (paso.pasos.isNotEmpty) ...[
          const SizedBox(height: 24),
          Tarjeta(
            radio: Radios.tarjetaPequena,
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                for (var i = 0; i < paso.pasos.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: c.acento, shape: BoxShape.circle),
                        child: Text(
                          '${i + 1}',
                          style: context.textos.labelLarge!.copyWith(color: c.sobreAcento),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(paso.pasos[i], style: context.textos.bodyMedium),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Última página: el nombre.
class _PaginaNombre extends StatelessWidget {
  const _PaginaNombre({required this.control, required this.alEnviar});

  final TextEditingController control;
  final VoidCallback alEnviar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      children: [
        _Cabecera(
          icono: Symbols.waving_hand_rounded,
          fondo: c.acento,
          color: c.sobreAcento,
          titulo: '¿Cómo te llamas?',
        ),
        const SizedBox(height: 12),
        Text(
          'Lo usaré para saludarte. Puedes cambiarlo cuando quieras en Ajustes.',
          style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: control,
          maxLength: 30,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          style: context.textos.titleMedium,
          decoration: const InputDecoration(
            hintText: 'Tu nombre',
            prefixIcon: Icon(Symbols.person_rounded),
          ),
          onSubmitted: (_) => alEnviar(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CopiaPage(desdeBienvenida: true)),
            ),
            icon: const Icon(Symbols.settings_backup_restore_rounded),
            label: const Text('¿Vienes de otro móvil? Recupera tu copia'),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SincPage(desdeBienvenida: true)),
            ),
            icon: const Icon(Symbols.devices_rounded),
            label: const Text('¿Ya usas Glaux en otro aparato? Trae tus datos'),
          ),
        ),
      ],
    );
  }
}
