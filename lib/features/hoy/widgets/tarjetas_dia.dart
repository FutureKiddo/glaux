import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comunes/componentes.dart';
import '../../../comunes/expresivo.dart';
import '../../../core/formato.dart';
import '../../../theme/colores_comfy.dart';
import '../../habitos/iconos_habito.dart';
import '../resumen_hoy.dart';
import '../../horario/modelos.dart';

/// Modo día: la clase de ahora (o el recreo, o la siguiente).
class TarjetaClaseActual extends StatelessWidget {
  const TarjetaClaseActual({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaClases;
    final textoTarjeta = context.textos.bodyMedium!.copyWith(color: par.texto);
    final minutoAhora = resumen.ahora.hour * 60 + resumen.ahora.minute;
    final inicio = resumen.proximoInicio;
    final textoProximoDia = inicio == null
        ? null
        : '${capitalizar(inicio.cuando)} empiezas con ${inicio.primera.asignatura.nombre} '
              'a las ${hora(inicio.primera.clase.inicio)}.';

    final (String etiqueta, IconData icono, String titulo, List<Widget> detalles) = switch (resumen.estado) {
      EnClase(:final actual, :final progreso) => (
        'Ahora',
        Symbols.school_rounded,
        actual.asignatura.nombre,
        [
          _Datos(aula: actual.clase.aula, texto: 'hasta las ${hora(actual.clase.fin)}', color: par.texto),
          const SizedBox(height: 16),
          BarraOndulada(valor: progreso, color: par.texto, fondo: par.texto.withValues(alpha: 0.2)),
          const SizedBox(height: 8),
          Text('Quedan ${actual.clase.fin - minutoAhora} min', style: textoTarjeta),
        ],
      ),
      EnRecreo(:final recreo) => (
        'Recreo',
        Symbols.coffee_rounded,
        'Toca descansar',
        [Text('Vuelves a clase a las ${hora(recreo.fin)}.', style: textoTarjeta)],
      ),
      AntesDeClase(:final siguiente, :final primeraDelDia) => (
        primeraDelDia ? 'Hoy empiezas con' : 'Siguiente clase',
        Symbols.schedule_rounded,
        siguiente.asignatura.nombre,
        [
          _Datos(aula: siguiente.clase.aula, texto: 'a las ${hora(siguiente.clase.inicio)}', color: par.texto),
          if (siguiente.clase.inicio - minutoAhora <= 120) ...[
            const SizedBox(height: 8),
            Text('Empieza en ${siguiente.clase.inicio - minutoAhora} min', style: textoTarjeta),
          ],
        ],
      ),
      ClasesTerminadas() => (
        'Clases terminadas',
        Symbols.check_circle_rounded,
        'Has terminado por hoy',
        [if (textoProximoDia != null) Text(textoProximoDia, style: textoTarjeta)],
      ),
      SinClaseHoy() => (
        'Hoy no hay clase',
        Symbols.wb_sunny_rounded,
        'Día libre',
        [if (textoProximoDia != null) Text(textoProximoDia, style: textoTarjeta)],
      ),
    };

    // Todo el ancho (dentro de la animación de cambio se encogería al texto).
    return SizedBox(
      width: double.infinity,
      child: Tarjeta(
        color: par.fondo,
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            // Adorno: una forma ondulada grande asomando por la esquina, que entra girando.
            Positioned(
              right: -46,
              top: -40,
              child: FormaQueGira(
                tamano: 170,
                lobulos: 12,
                color: par.texto.withValues(alpha: context.colores.esOscuro ? 0.10 : 0.07),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Pildora(texto: etiqueta, icono: icono, fondo: par.texto, colorTexto: par.fondo),
                  const SizedBox(height: 14),
                  Text(titulo, style: textoGrande(context).copyWith(color: par.texto)),
                  const SizedBox(height: 6),
                  ...detalles,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aula y hora en una fila con iconos.
class _Datos extends StatelessWidget {
  const _Datos({required this.aula, required this.texto, required this.color});

  final String? aula;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final estilo = context.textos.bodyLarge!.copyWith(color: color);
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      children: [
        if (aula != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Symbols.location_on_rounded, size: 18, color: color),
              const SizedBox(width: 4),
              Text(aula!, style: estilo),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Symbols.schedule_rounded, size: 18, color: color),
            const SizedBox(width: 4),
            Text(texto, style: estilo),
          ],
        ),
      ],
    );
  }
}

/// Lo que queda hoy: clases y hábitos con hora, en orden.
class ListaSiguientes extends StatelessWidget {
  const ListaSiguientes({super.key, required this.clases, this.habitos = const [], this.actividades = const []});

  final List<ClaseDelDia> clases;
  final List<HabitoDeHoy> habitos;
  final List<Actividad> actividades;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final entradas = <(int, Widget)>[
      for (final x in clases)
        (
          x.clase.inicio,
          _FilaAgenda(
            inicio: x.clase.inicio,
            marca: c.asignatura(x.asignatura.colorId).marca,
            titulo: x.asignatura.nombre,
            subtitulo: x.clase.aula,
            fin: x.clase.fin,
          ),
        ),
      for (final h in habitos)
        (
          h.habito.hora!,
          _FilaAgenda(
            inicio: h.habito.hora!,
            icono: iconoHabito(h.habito.icono),
            titulo: h.habito.nombre,
            subtitulo: 'Hábito',
          ),
        ),
      for (final a in actividades)
        (
          a.inicio,
          _FilaAgenda(
            inicio: a.inicio,
            marca: c.asignatura(a.colorId).marca,
            titulo: a.nombre,
            subtitulo: a.lugar ?? 'Extraescolar',
            fin: a.fin,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EtiquetaTarjeta(icono: Symbols.format_list_bulleted_rounded, texto: 'Después'),
          for (final (_, fila) in entradas) ...[const SizedBox(height: 14), fila],
        ],
      ),
    );
  }
}

/// Una fila de la agenda: hora, color (clase) o icono (hábito), título y detalle.
class _FilaAgenda extends StatelessWidget {
  const _FilaAgenda({required this.inicio, required this.titulo, this.subtitulo, this.marca, this.icono, this.fin});

  final int inicio;
  final String titulo;
  final String? subtitulo;
  final Color? marca;
  final IconData? icono;
  final int? fin;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Row(
      children: [
        // La hora no se parte nunca (con la letra grande, la columna crece con ella).
        SizedBox(
          width: MediaQuery.textScalerOf(context).scale(48),
          child: Text(hora(inicio), maxLines: 1, softWrap: false, style: context.textos.labelLarge!.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        // Barrita de color (clase) o icono (hábito), en el mismo hueco.
        SizedBox(
          width: 20,
          height: 36,
          child: marca != null
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(color: marca, borderRadius: BorderRadius.circular(4)),
                  ),
                )
              : Icon(icono, size: 20, color: c.acentoTexto),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
              if (subtitulo != null)
                Text(subtitulo!, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
            ],
          ),
        ),
        if (fin != null) Text(hora(fin!), style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
      ],
    );
  }
}
