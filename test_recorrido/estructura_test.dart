// Las pestañas nuevas (Hoy con accesos, Estudiar y Tú) en móvil, letra muy grande + oscuro y PC.
import 'package:flutter/foundation.dart';

import 'recorrido.dart';

void main() {
  const inicios = [Inicio.hoy, Inicio.apuntes, Inicio.notas, Inicio.yo];
  probarConfig(const Config('estructura_movil', niveles: 2), inicios: inicios);
  probarConfig(
    const Config('estructura_grande', niveles: 2, guardado: {'tema.tamanoTexto': 'muyGrande', 'tema.modo': 'oscuro'}),
    inicios: inicios,
  );
  probarConfig(
    const Config('estructura_pc', ancho: 1280, alto: 800, plataforma: TargetPlatform.windows, niveles: 2),
    inicios: inicios,
  );
}
