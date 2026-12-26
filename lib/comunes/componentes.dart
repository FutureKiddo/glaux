// Piezas de diseño que se repiten en toda la app.
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import '../theme/tema_app.dart';
import 'expresivo.dart';
import 'transiciones.dart';

/// Tarjeta con bordes muy redondeados. Si tiene [onTap], se puede tocar.
class Tarjeta extends StatelessWidget {
  const Tarjeta({
    super.key,
    required this.child,
    this.color,
    this.radio = Radios.tarjetaGrande,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.abre,
    this.cristal = false,
  });

  final Widget child;
  final Color? color;
  final double radio;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// La pantalla que abre al tocarla: crece desde la tarjeta (en vez de [onTap]).
  final Widget Function()? abre;

  /// De cristal aunque no haya un FondoAurora detrás (si lo hay, ya lo es).
  final bool cristal;

  @override
  Widget build(BuildContext context) {
    final abre = this.abre;
    final onTap = abre == null ? this.onTap : () => abrirDesde<void>(context, abre(), radio: radio);
    if (cristal || FondoAurora.detras(context)) {
      final contenido = Cristal(
        radio: radio,
        desenfoque: 0,
        tinte: color,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
        ),
      );
      return onTap == null ? contenido : Pulsable(escala: 0.975, child: contenido);
    }
    final tarjeta = Material(
      color: color ?? context.colores.superficie,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    // Las que se pueden tocar se hunden un poco y rebotan.
    return onTap == null ? tarjeta : Pulsable(escala: 0.975, child: tarjeta);
  }
}

/// Etiqueta pequeña con icono que encabeza una tarjeta ("Para esta noche").
class EtiquetaTarjeta extends StatelessWidget {
  const EtiquetaTarjeta({super.key, required this.icono, required this.texto, this.color});

  final IconData icono;
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colores.textoSecundario;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icono, size: 18, color: c, weight: 600),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            texto,
            style: context.textos.labelLarge!.copyWith(color: c),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Etiqueta en forma de píldora.
class Pildora extends StatelessWidget {
  const Pildora({super.key, required this.texto, this.icono, this.fondo, this.colorTexto});

  final String texto;
  final IconData? icono;
  final Color? fondo;
  final Color? colorTexto;

  @override
  Widget build(BuildContext context) {
    final colorT = colorTexto ?? context.colores.texto;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: fondo ?? context.colores.superficie2,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 16, color: colorT, weight: 600),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              texto,
              style: context.textos.labelMedium!.copyWith(color: colorT),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra de progreso redondeada: se rellena al aparecer y se mueve al cambiar.
class BarraProgreso extends StatelessWidget {
  const BarraProgreso({
    super.key,
    required this.valor,
    required this.color,
    required this.fondo,
    this.alto = 8,
  });

  final double valor;
  final Color color;
  final Color fondo;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto),
      child: Container(
        height: alto,
        color: fondo,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
          duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, x, hijo) => FractionallySizedBox(widthFactor: x, heightFactor: 1, child: hijo),
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(alto)),
          ),
        ),
      ),
    );
  }
}

/// Título de una sección de la pantalla, con un texto opcional a la derecha.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.extra});

  final String texto;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(flex: 3, child: Text(texto, style: context.textos.titleMedium)),
          if (extra != null) ...[
            const SizedBox(width: 8),
            Flexible(
              flex: 2,
              child: Text(
                extra!,
                style: context.textos.labelLarge!.copyWith(color: context.colores.textoSecundario),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Punto del color de una asignatura.
class PuntoAsignatura extends StatelessWidget {
  const PuntoAsignatura(this.colorId, {super.key, this.tamano = 10});

  final String colorId;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: context.colores.asignatura(colorId).marca,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Pantalla "en construcción" para funciones de fases posteriores.
class Proximamente extends StatelessWidget {
  const Proximamente({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.fase,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final int fase;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: c.superficie2,
              borderRadius: BorderRadius.circular(Radios.boton),
            ),
            child: Icon(icono, color: c.acentoTexto, size: 28),
          ),
          const SizedBox(height: 16),
          Text(titulo, style: context.textos.titleLarge),
          const SizedBox(height: 6),
          Text(texto, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
          const SizedBox(height: 16),
          Pildora(texto: 'Llega en la fase $fase', icono: Symbols.construction_rounded),
        ],
      ),
    );
  }
}

/// Fila del bento: tarjetas lado a lado, todas con la altura de la más alta.
/// [flex]: lo que ocupa cada una (por defecto, lo mismo).
class FilaBento extends StatelessWidget {
  const FilaBento({super.key, required this.children, this.flex});

  final List<Widget> children;
  final List<int>? flex;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, hijo) in children.indexed) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(flex: flex?[i] ?? 1, child: hijo),
          ],
        ],
      ),
    );
  }
}

/// Columna del bento (dentro de una FilaBento): tarjetas una encima de otra que
/// se reparten el alto.
class ColumnaBento extends StatelessWidget {
  const ColumnaBento({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, hijo) in children.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          Expanded(child: hijo),
        ],
      ],
    );
  }
}

/// Una baldosa del bento: un icono en su forma, un valor grande y lo que es.
/// [par]: sus colores (si no, cristal normal con el acento).
class Baldosa extends StatelessWidget {
  const Baldosa({
    super.key,
    required this.icono,
    required this.texto,
    this.valor,
    this.par,
    this.onTap,
    this.abre,
    this.lobulos = 8,
  });

  final IconData icono;
  final String texto;
  final String? valor;
  final ParTonal? par;
  final VoidCallback? onTap;
  final Widget Function()? abre;
  final int lobulos;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final colorTexto = par?.texto ?? c.texto;
    final colorIcono = par?.texto ?? c.acentoTexto;
    final fondoIcono = par == null
        ? Color.alphaBlend(c.acento.withValues(alpha: c.esOscuro ? 0.18 : 0.38), c.superficie)
        : par!.texto.withValues(alpha: 0.12);
    return Tarjeta(
      color: par?.fondo,
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      abre: abre,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconoEnForma(icono: icono, color: colorIcono, fondo: fondoIcono, lobulos: lobulos),
          const SizedBox(height: 18),
          if (valor != null)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(valor!, style: numeroGrande(context).copyWith(fontSize: 34, color: colorTexto)),
            ),
          Text(
            texto,
            style: (valor == null ? context.textos.titleMedium : context.textos.labelLarge)!.copyWith(color: colorTexto),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
