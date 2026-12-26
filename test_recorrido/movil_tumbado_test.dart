// Móvil tumbado (como en la captura del visor de PDF) con la letra muy grande:
// lo que no cabe a lo alto, sobre todo la barra lateral.
import 'recorrido.dart';

void main() => probarConfig(const Config('movil_tumbado', ancho: 860, alto: 390, niveles: 2, guardado: {'tema.tamanoTexto': 'muyGrande'}));
