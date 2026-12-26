// Ordenador con Windows (ventana de 1280x800): barra lateral, sin cámara, Ollama...
import 'package:flutter/foundation.dart';

import 'recorrido.dart';

void main() => probarConfig(const Config('pc', ancho: 1280, alto: 800, plataforma: TargetPlatform.windows));
