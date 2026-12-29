// Las barras para cambiar de pestaña:
//  - BarraNavegacion: abajo, en el móvil (dentro de la píldora de cristal).
//  - BarraLateral: a la izquierda, en la tablet y el ordenador (un panel de
//    cristal con el logo, las pestañas, el Pomodoro y tú).
// En las dos, la pestaña elegida lleva un indicador que se desliza con un
// muelle y se estira un poco mientras se mueve (Material 3 Expressive).
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/animaciones.dart';
import '../comunes/expresivo.dart';
import '../core/formato.dart';
import '../core/reloj.dart';
import '../features/perfil/perfil_provider.dart';
import '../features/pomodoro/pomodoro_provider.dart';
import '../navegacion.dart';
import '../theme/colores_comfy.dart';
import '../features/perfil/editar_perfil.dart' show IconoPerfil;
import '../features/perfil/imagenes_perfil.dart';
import 'marco.dart' show destinosApp;
import 'pc.dart' show TeclaPc;
import '../core/plataforma.dart' show esEscritorio;
import 'ventana.dart';

/// El índice elegido, moviéndose con un muelle hacia [indice]: [constructor]
/// recibe la posición (con decimales mientras se mueve) y cuánto se estira.
class _Deslizante extends StatefulWidget {
  const _Deslizante({required this.indice, required this.constructor});

  final int indice;
  final Widget Function(double posicion, double estirar) constructor;

  @override
  State<_Deslizante> createState() => _DeslizanteState();
}

class _DeslizanteState extends State<_Deslizante> with SingleTickerProviderStateMixin {
  late final _control = AnimationController.unbounded(vsync: this, value: widget.indice.toDouble());

  @override
  void didUpdateWidget(_Deslizante antes) {
    super.didUpdateWidget(antes);
    if (antes.indice == widget.indice) return;
    if (sinAnimaciones(context)) {
      _control.value = widget.indice.toDouble();
    } else {
      _control.animateWith(SpringSimulation(Muelles.normal, _control.value, widget.indice.toDouble(), _control.velocity));
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _control,
    // Se estira con la velocidad (como una gota), hasta un tope.
    builder: (context, _) => widget.constructor(_control.value, (_control.velocity.abs() * 3).clamp(0.0, 26.0)),
  );
}

/// Un número sobre el icono (cosas nuevas en ese destino).
Widget _conAviso(Widget icono, int aviso) => Badge(isLabelVisible: aviso > 0, label: Text('$aviso'), child: icono);

// =====================================================================
// Abajo (móvil)
// =====================================================================

/// La barra de abajo del móvil: los cinco destinos con su nombre; el elegido
/// lleva el indicador de color detrás del icono, que se desliza al cambiar.
class BarraNavegacion extends StatelessWidget {
  const BarraNavegacion({super.key, required this.seleccionada, required this.alElegir, this.avisos = const {}});

  final int seleccionada;
  final ValueChanged<int> alElegir;

  /// Números sobre los iconos (índice → cuántos).
  final Map<int, int> avisos;

  static const alto = 70.0;
  static const _anchoIndicador = 60.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return SizedBox(
      height: alto,
      child: LayoutBuilder(
        builder: (context, limites) {
          final ancho = limites.maxWidth / destinosApp.length;
          return Stack(
            children: [
              _Deslizante(
                indice: seleccionada,
                constructor: (pos, estirar) => Positioned(
                  left: pos * ancho + (ancho - _anchoIndicador - estirar) / 2,
                  top: 9,
                  width: _anchoIndicador + estirar,
                  height: 32,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(color: c.acento, shape: const StadiumBorder()),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (icono, texto)) in destinosApp.indexed)
                    Expanded(
                      child: _BotonAbajo(
                        icono: icono,
                        texto: texto,
                        elegida: i == seleccionada,
                        aviso: avisos[i] ?? 0,
                        alTocar: () => alElegir(i),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BotonAbajo extends StatelessWidget {
  const _BotonAbajo({required this.icono, required this.texto, required this.elegida, required this.aviso, required this.alTocar});

  final IconData icono;
  final String texto;
  final bool elegida;
  final int aviso;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final icon = Icon(icono, fill: elegida ? 1 : 0, color: elegida ? c.sobreAcento : c.textoSecundario, size: 24);
    return Semantics(
      button: true,
      selected: elegida,
      child: Pulsable(
        escala: 0.9,
        child: InkResponse(
          onTap: alTocar,
          radius: 34,
          highlightShape: BoxShape.rectangle,
          customBorder: const StadiumBorder(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 32,
                child: Center(child: _conAviso(elegida ? SaltaAlAparecer(child: icon) : icon, aviso)),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  texto,
                  maxLines: 1,
                  style: context.textos.labelMedium!.copyWith(
                    color: elegida ? c.texto : c.textoSecundario,
                    fontWeight: elegida ? FontWeight.w900 : FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// A la izquierda (tablet y ordenador)
// =====================================================================

/// La barra lateral: un panel de cristal con el logo y la fecha, las pestañas,
/// el Pomodoro a mano y, abajo, tú y los ajustes. [ancha]: con los nombres al
/// lado; si no, debajo de cada icono. [baja]: poca altura (sin logo ni Pomodoro).
class BarraLateral extends ConsumerWidget {
  const BarraLateral({
    super.key,
    required this.ancha,
    required this.baja,
    required this.alElegir,
    required this.alAjustes,
    required this.alPomodoro,
  });

  final bool ancha;
  final bool baja;
  final ValueChanged<int> alElegir;
  final VoidCallback alAjustes;
  final VoidCallback alPomodoro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pestana = ref.watch(pestanaProvider);
    // SafeArea: arriba la barra de estado (la hora, la batería) y abajo la de gestos.
    return SafeArea(
      right: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, Ventana.activa ? 4 : 8, 4, 12),
        child: Cristal(
          radio: 28,
          desenfoque: 20,
          // Está fuera de las pantallas (en el marco): los botones necesitan su Material.
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                if (!baja) _Cabecera(ancha: ancha),
                Expanded(
                  // Si no caben (ventana muy baja con la letra grande), se desplazan.
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(vertical: baja ? 6 : 4),
                    child: _Destinos(ancha: ancha, seleccionada: pestana, avisos: const {}, alElegir: alElegir),
                  ),
                ),
                if (!baja) _Pomodoro(ancha: ancha, alTocar: alPomodoro),
                _Pie(ancha: ancha, alTu: () => alElegir(destinosApp.length - 1), alAjustes: alAjustes),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El logo (el búho) con el nombre y la fecha de hoy.
class _Cabecera extends ConsumerWidget {
  const _Cabecera({required this.ancha});

  final bool ancha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    // El búho de Glaux.
    final logo = ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Image.asset('assets/glaux.png', width: 46, height: 46, filterQuality: FilterQuality.medium),
    );
    if (!ancha) return Padding(padding: const EdgeInsets.only(top: 18, bottom: 10), child: logo);
    final hoy = ref.watch(ahoraProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
      child: Row(
        children: [
          logo,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Glaux', style: textoGrande(context).copyWith(fontSize: 24), maxLines: 1),
                Text(
                  capitalizar(fechaLarga(hoy)),
                  style: context.textos.labelMedium!.copyWith(color: c.textoSecundario),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Destinos extends StatelessWidget {
  const _Destinos({required this.ancha, required this.seleccionada, required this.avisos, required this.alElegir});

  final bool ancha;
  final int seleccionada;
  final Map<int, int> avisos;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // Con letra grande, cada pestaña crece un poco (si no, el nombre no cabe).
    final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    final alto = ancha ? 52.0 : 72.0 * escala;
    return SizedBox(
      height: alto * destinosApp.length,
      child: Stack(
        children: [
          _Deslizante(
            indice: seleccionada,
            constructor: (pos, estirar) => ancha
                // Ancha: la píldora ocupa toda la fila.
                ? Positioned(
                    left: 10,
                    right: 10,
                    top: pos * alto + 3 - estirar / 2,
                    height: alto - 6 + estirar,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: c.acento, shape: const StadiumBorder()),
                    ),
                  )
                // Estrecha: la píldora va detrás del icono (el nombre, debajo).
                : Positioned(
                    left: 0,
                    right: 0,
                    top: pos * alto + 6 - estirar / 2,
                    height: 32 + estirar,
                    child: Center(
                      child: SizedBox(
                        width: 58,
                        height: 32 + estirar,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(color: c.acento, shape: const StadiumBorder()),
                        ),
                      ),
                    ),
                  ),
          ),
          Column(
            children: [
              for (final (i, (icono, texto)) in destinosApp.indexed)
                SizedBox(
                  height: alto,
                  child: _BotonLateral(
                    icono: icono,
                    texto: texto,
                    atajo: 'Ctrl+${i + 1}',
                    ancha: ancha,
                    elegida: i == seleccionada,
                    aviso: avisos[i] ?? 0,
                    alTocar: () => alElegir(i),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BotonLateral extends StatelessWidget {
  const _BotonLateral({
    required this.icono,
    required this.texto,
    required this.atajo,
    required this.ancha,
    required this.elegida,
    required this.aviso,
    required this.alTocar,
  });

  final IconData icono;
  final String texto;
  final String atajo;
  final bool ancha;
  final bool elegida;
  final int aviso;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final color = elegida ? c.sobreAcento : c.texto;
    final icon = Icon(icono, fill: elegida ? 1 : 0, color: elegida ? c.sobreAcento : c.textoSecundario, size: 24);
    final conSalto = elegida ? SaltaAlAparecer(child: icon) : icon;
    final estilo = (ancha ? context.textos.labelLarge! : context.textos.labelMedium!).copyWith(
      fontSize: ancha ? 16 : null,
      color: ancha ? color : (elegida ? c.texto : c.textoSecundario),
      fontWeight: elegida ? FontWeight.w900 : FontWeight.w700,
    );

    final contenido = ancha
        ? Padding(
            padding: EdgeInsets.only(left: esEscritorio ? 22 : 26, right: esEscritorio ? 14 : 26),
            child: Row(
              children: [
                conSalto,
                const SizedBox(width: 14),
                Expanded(
                  child: Text(texto, style: estilo, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                // En el ordenador, su atajo dibujado («Ctrl 2»).
                if (esEscritorio && aviso == 0) TeclaPc(atajo.replaceAll('+', ' '), oscura: elegida),
                if (aviso > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: ShapeDecoration(color: elegida ? c.sobreAcento : c.acento, shape: const StadiumBorder()),
                    child: Text('$aviso', style: context.textos.labelMedium!.copyWith(color: elegida ? c.acento : c.sobreAcento)),
                  ),
              ],
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 6),
              SizedBox(height: 32, child: Center(child: _conAviso(conSalto, aviso))),
              const SizedBox(height: 4),
              // Una sola línea, encogiéndose si hace falta (con letra grande «Semana» se partía).
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(texto, style: estilo, maxLines: 1, softWrap: false),
              ),
            ],
          );

    return Semantics(
      button: true,
      selected: elegida,
      child: Tooltip(
        message: '$texto ($atajo)',
        waitDuration: const Duration(milliseconds: 600),
        excludeFromSemantics: true,
        child: Pulsable(
          escala: 0.95,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            child: InkWell(onTap: alTocar, customBorder: const StadiumBorder(), child: contenido),
          ),
        ),
      ),
    );
  }
}

/// El Pomodoro a mano: si está en marcha, cuándo acaba; si no, para empezar.
class _Pomodoro extends ConsumerWidget {
  const _Pomodoro({required this.ancha, required this.alTocar});

  final bool ancha;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final estado = ref.watch(pomodoroProvider);
    final fin = estado.fin;
    final boton = IconoEnForma(
      icono: estado.enMarcha ? Symbols.timer_rounded : Symbols.play_arrow_rounded,
      color: c.sobreAcento,
      fondo: c.acento,
      tamano: 40,
    );
    if (!ancha) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Tooltip(
          message: 'Pomodoro',
          child: Pulsable(
            escala: 0.9,
            child: InkWell(onTap: alTocar, customBorder: const CircleBorder(), child: boton),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Pulsable(
        escala: 0.97,
        child: Material(
          color: Color.alphaBlend(c.acento.withValues(alpha: c.esOscuro ? 0.12 : 0.22), c.superficie.withValues(alpha: 0.6)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: alTocar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          estado.enMarcha ? estado.fase.nombre : 'Pomodoro',
                          style: context.textos.labelLarge!.copyWith(fontWeight: FontWeight.w900),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          fin != null
                              ? 'Acaba a las ${hora(fin.hour * 60 + fin.minute)}'
                              : estado.enPausa
                              ? 'En pausa'
                              : 'Ponte a estudiar',
                          style: context.textos.labelMedium!.copyWith(color: c.textoSecundario),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  boton,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Abajo: tú (lleva a la pestaña Tú) y los ajustes.
class _Pie extends ConsumerWidget {
  const _Pie({required this.ancha, required this.alTu, required this.alAjustes});

  final bool ancha;
  final VoidCallback alTu;
  final VoidCallback alAjustes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final inicial = nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase();
    final conFoto = ref.watch(imagenesPerfilProvider.select((i) => i.icono != null));
    final avatar = conFoto
        ? const IconoPerfil(tamano: 36)
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: Color.alphaBlend(c.acento.withValues(alpha: c.esOscuro ? 0.25 : 0.45), c.superficie),
              shape: const FormaGalleta(lobulos: 8, onda: 0.07),
            ),
            child: SizedBox.square(
              dimension: 36,
              child: Center(
                child: Text(inicial, style: context.textos.titleMedium!.copyWith(color: c.acentoTexto)),
              ),
            ),
          );
    final ajustes = IconButton(tooltip: 'Ajustes (Ctrl+coma)', onPressed: alAjustes, icon: const Icon(Symbols.settings_rounded));
    if (!ancha) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          children: [
            Tooltip(
              message: nombre.isEmpty ? 'Tú' : nombre,
              child: InkWell(onTap: alTu, customBorder: const CircleBorder(), child: avatar),
            ),
            const SizedBox(height: 4),
            ajustes,
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: alTu,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    avatar,
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        nombre.isEmpty ? 'Tú' : nombre,
                        style: context.textos.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ajustes,
        ],
      ),
    );
  }
}
