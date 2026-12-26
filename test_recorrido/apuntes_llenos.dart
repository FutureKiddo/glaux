// Apuntes con cosas dentro para el recorrido: un bloque con temas, un PDF de
// verdad, una foto, un texto, algo «por ordenar» y un PDF a medio leer.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/apuntes/archivos.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Carpeta donde se guardan los archivos durante el recorrido.
final carpetaApuntes = Directory.systemTemp.createTempSync('lucero_recorrido');

/// Que la app guarde y lea los archivos en [carpetaApuntes].
List<Override> get archivosDePrueba => [
      servicioArchivosProvider.overrideWith((ref) => ServicioArchivos(ref.watch(repositorioProvider), raiz: () async => carpetaApuntes)),
    ];

Future<void> llenarApuntes(Repositorio repo) async {
  final servicio = ServicioArchivos(repo, raiz: () async => carpetaApuntes);
  final bloque = await repo.crearCarpeta(asignaturaId: 'fis', nombre: 'Bloque 1: Mecánica');
  await repo.anadirTemas('fis', ['Cinemática', 'Dinámica', 'Energía y trabajo'], carpetaId: bloque);
  await repo.anadirTemas('ing', ['Vocabulario de playa']);
  final temas = await repo.db.select(repo.db.temas).get();
  String tema(String titulo) => temas.firstWhere((t) => t.titulo == titulo).id;

  await servicio.guardar(
    [
      ArchivoNuevo(nombre: 'Apuntes de cinemática.pdf', bytes: pdfMinimo('Cinematica: v = d / t')),
      ArchivoNuevo(nombre: 'Pizarra.png', bytes: base64Decode(_png)),
      ArchivoNuevo(nombre: 'Fórmulas.txt', bytes: utf8.encode('Velocidad: v = d / t\nAceleración: a = Δv / Δt\n')),
    ],
    Sitio(asignaturaId: 'fis', carpetaId: bloque, temaId: tema('Cinemática')),
  );
  final ingles = await servicio.guardar(
    [ArchivoNuevo(nombre: 'Beach vocabulary.pdf', bytes: pdfMinimo('Beach: sand, waves, towel'))],
    Sitio(asignaturaId: 'ing', temaId: tema('Vocabulario de playa')),
  );
  await repo.guardarLectura(ingles.guardados.single.id, pagina: 1, paginas: 1);
  await servicio.guardar([ArchivoNuevo(nombre: 'Horario de tutorías.pdf', bytes: pdfMinimo('Tutorias: martes 11:15'))], Sitio.porOrdenar);
}

/// Un PDF de una página con [texto] (bien formado, para que el lector lo abra).
Uint8List pdfMinimo(String texto) {
  final contenido = 'BT /F1 18 Tf 20 100 Td ($texto) Tj ET';
  final objetos = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 400 200] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    '<< /Length ${contenido.length} >>\nstream\n$contenido\nendstream',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  final b = StringBuffer('%PDF-1.4\n');
  final posiciones = <int>[];
  for (final (i, o) in objetos.indexed) {
    posiciones.add(b.length);
    b.write('${i + 1} 0 obj\n$o\nendobj\n');
  }
  final xref = b.length;
  b.write('xref\n0 ${objetos.length + 1}\n0000000000 65535 f \n');
  for (final p in posiciones) {
    b.write('${p.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write('trailer\n<< /Size ${objetos.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(latin1.encode(b.toString()));
}

/// Una imagen PNG de 1x1.
const _png = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
