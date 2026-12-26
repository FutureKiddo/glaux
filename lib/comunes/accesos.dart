// Botones de acceso rápido (Hoy, Asignaturas...): un panel gris con un icono y su nombre.
import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import '../theme/tema_app.dart';
import 'expresivo.dart';
import 'transiciones.dart';

class AccesoRapido {
  const AccesoRapido({required this.icono, required this.texto, this.alTocar, this.abre, this.aviso})
    : assert(alTocar != null || abre != null);

  final IconData icono;
  final String texto;
  final VoidCallback? alTocar;

  /// La pantalla que abre: crece desde el botón.
  final Widget Function()? abre;

  /// Un número encima del icono (repasos de hoy, mensajes nuevos...).
  final int? aviso;
}

/// Fila de accesos rápidos, repartidos a lo ancho (estilo Mármol: paneles grises iguales).
class FilaAccesos extends StatelessWidget {
  const FilaAccesos({super.key, required this.accesos});

  final List<AccesoRapido> accesos;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, a) in accesos.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _BotonAcceso(acceso: a)),
        ],
      ],
    );
  }
}

/// Un acceso: panel gris sin borde con el icono arriba y el nombre debajo; al
/// pulsarlo se hunde un poco y rebota.
class _BotonAcceso extends StatelessWidget {
  const _BotonAcceso({required this.acceso});

  final AccesoRapido acceso;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final a = acceso;
    return Semantics(
      button: true,
      label: a.aviso == null || a.aviso == 0 ? a.texto : '${a.texto}, ${a.aviso}',
      excludeSemantics: true,
      child: Pulsable(
        escala: 0.95,
        child: Material(
          color: c.superficie,
          borderRadius: BorderRadius.circular(Radios.tarjetaGrande),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: a.abre == null ? a.alTocar : () => abrirDesde<void>(context, a.abre!(), radio: Radios.tarjetaGrande),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
              child: Column(
                children: [
                  Badge(
                    isLabelVisible: (a.aviso ?? 0) > 0,
                    label: Text('${a.aviso}'),
                    child: Icon(a.icono, color: c.texto, size: 22),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      a.texto,
                      maxLines: 1,
                      style: context.textos.labelMedium!.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
