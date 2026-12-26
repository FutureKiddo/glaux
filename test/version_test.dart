import 'dart:io';

import 'package:app_estudios/config/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('La versión de Ajustes es la de pubspec.yaml', () {
    final linea = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    final version = linea.substring('version:'.length).trim().split('+').first;
    expect(kVersionApp, version, reason: 'Cambia kVersionApp en lib/config/app_info.dart');
  });
}
