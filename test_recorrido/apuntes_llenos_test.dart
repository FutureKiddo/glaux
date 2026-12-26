// Apuntes con bloques, temas y archivos (PDF, foto, texto), en el móvil y en el PC.
import 'package:flutter/foundation.dart';

import 'recorrido.dart';

void main() {
  probarConfig(const Config('apuntes_movil', conApuntes: true, maxToques: 900), inicios: const [Inicio.apuntes]);
  probarConfig(
    const Config('apuntes_pc', ancho: 1280, alto: 800, plataforma: TargetPlatform.windows, conApuntes: true, maxToques: 900),
    inicios: const [Inicio.apuntes],
  );
}
