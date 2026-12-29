// Las secciones en el ordenador: si la ventana tiene sitio, sus pantallas de PC (en columnas);
// si se hace estrecha, las de siempre (como en la tablet).
import 'package:material_ui/material_ui.dart';

import '../navegacion.dart';
import 'asignaturas_pc.dart';
import 'hoy_pc.dart';
import 'pc.dart';
import 'semana_pc.dart';
import 'tu_pc.dart';

class SeccionPc extends StatelessWidget {
  const SeccionPc({super.key, required this.seccion});

  final Seccion seccion;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) => !usarPc(caja.maxWidth)
        ? paginaDe(seccion)
        : switch (seccion) {
            Seccion.hoy => const HoyPc(),
            Seccion.semana => const SemanaPc(),
            Seccion.asignaturas => const AsignaturasPc(),
            Seccion.tu => const TuPc(),
          },
  );
}
