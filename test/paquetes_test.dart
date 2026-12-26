import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_estudios/datos/repositorio.dart';
import 'package:archive/archive.dart';
import 'package:app_estudios/datos/sincronizacion.dart';
import 'package:app_estudios/features/apuntes/archivos.dart';
import 'package:app_estudios/features/apuntes/compartir_apuntes.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/features/apuntes/paquetes.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/temario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';
import 'sincronizacion_test.dart' show PrefsFalsas;

const ingles = Asignatura(id: 'ing', nombre: 'Inglés', colorId: 'tonal:lavanda');

ArchivoNuevo texto(String nombre, String contenido) =>
    ArchivoNuevo(nombre: nombre, bytes: Uint8List.fromList(utf8.encode(contenido)));

/// Un "aparato": su base de datos, su carpeta de archivos y su servicio.
class Aparato {
  Aparato(String nombre)
      : db = baseDatosDePrueba(),
        raiz = Directory.systemTemp.createTempSync('lucero_$nombre') {
    repo = Repositorio(db);
    servicio = ServicioArchivos(repo, raiz: () async => raiz);
  }

  final dynamic db;
  final Directory raiz;
  late final Repositorio repo;
  late final ServicioArchivos servicio;

  Future<ArbolApuntes> arbol() async => ArbolApuntes(
        carpetas: await repo.verCarpetas().first,
        temas: await repo.verTemas().first,
        archivos: await repo.verArchivos().first,
      );

  Future<void> cerrar() async {
    await db.close();
    raiz.deleteSync(recursive: true);
  }
}

void main() {
  late Aparato yo;
  late Aparato companero;

  setUp(() async {
    yo = Aparato('yo');
    companero = Aparato('companero');
    // Inglés › Bloque 2 › (Listening) y el tema "Beach vocabulary" con dos archivos.
    final b2 = await yo.repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Bloque 2');
    final listening = await yo.repo.crearCarpeta(asignaturaId: 'ing', padreId: b2, nombre: 'Listening');
    await yo.repo.anadirTemas('ing', ['Beach vocabulary'], carpetaId: b2);
    final tema = (await yo.repo.verTemas().first).single;
    await yo.repo.guardarTema(tema.marcarEstudiado(DateTime(2026, 10, 10)));
    await yo.servicio.guardar([texto('worksheet.pdf', '%PDF beach'), texto('pizarra.jpg', 'foto')],
        Sitio(asignaturaId: 'ing', carpetaId: b2, temaId: tema.id));
    await yo.servicio.guardar([texto('song.mp3', 'la la la')], Sitio(asignaturaId: 'ing', carpetaId: listening));
  });

  tearDown(() async {
    await yo.cerrar();
    await companero.cerrar();
  });

  test('Un tema con sus archivos: se empaqueta y otro alumno lo recibe donde quiere', () async {
    final arbol = await yo.arbol();
    final tema = arbol.temas.single;
    final f = await crearPaquete(
      arbol: arbol,
      servicio: yo.servicio,
      asignatura: ingles,
      temaId: tema.id,
      de: 'Lucía',
      carpetaSalida: () async => yo.raiz,
    );
    expect(f.path, endsWith('Beach vocabulary.glaux'));
    final bytes = await f.readAsBytes();
    final c = revisarPaquete(bytes);
    expect((c.nombre, c.tipo, c.de, c.temas, c.archivos), ('Beach vocabulary', 'tema', 'Lucía', 1, 2));

    // El compañero lo guarda en su Inglés › Vocabulario.
    final voc = await companero.repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Vocabulario');
    await importarPaquete(bytes, Sitio(asignaturaId: 'ing', carpetaId: voc), repo: companero.repo, servicio: companero.servicio);
    final suyo = await companero.arbol();
    final t = suyo.temas.single;
    expect((t.titulo, t.carpetaId, t.estado), ('Beach vocabulary', voc, EstadoTema.pendiente)); // sin empezar
    expect(t.id, isNot(tema.id)); // ids nuevos
    final archivos = suyo.archivosDelTema(t.id);
    expect(archivos.map((a) => a.nombreCompleto).toSet(), {'worksheet.pdf', 'pizarra.jpg'});
    expect(await (await companero.servicio.fichero(archivos.firstWhere((a) => a.extension == 'pdf'))).readAsString(),
        '%PDF beach');
  });

  test('Un paquete .lucero de antes del cambio de nombre (lucero.json, firma «Lucero») se sigue abriendo', () async {
    final arbol = await yo.arbol();
    final f = await crearPaquete(
      arbol: arbol,
      servicio: yo.servicio,
      asignatura: ingles,
      temaId: arbol.temas.single.id,
      carpetaSalida: () async => yo.raiz,
    );
    // Lo rehace como lo hacía Lucero: lucero.json dentro y 'app': 'Lucero'.
    final zip = ZipDecoder().decodeBytes(await f.readAsBytes());
    final datos = jsonDecode(utf8.decode(zip.findFile('glaux.json')!.content as List<int>)) as Map<String, dynamic>;
    expect(datos['app'], 'Glaux');
    datos['app'] = 'Lucero';
    final viejo = Archive();
    final texto = utf8.encode(jsonEncode(datos));
    viejo.addFile(ArchiveFile('lucero.json', texto.length, texto));
    for (final a in zip.files.where((a) => a.name != 'glaux.json')) {
      viejo.addFile(ArchiveFile(a.name, a.size, a.content));
    }
    final bytes = Uint8List.fromList(ZipEncoder().encode(viejo));
    expect(esPaquete('Beach vocabulary.lucero') && esPaquete('Beach vocabulary.GLAUX') && !esPaquete('x.zip'), isTrue);
    expect(revisarPaquete(bytes).temas, 1);
    final voc = await companero.repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Vocabulario');
    await importarPaquete(bytes, Sitio(asignaturaId: 'ing', carpetaId: voc), repo: companero.repo, servicio: companero.servicio);
    expect((await companero.arbol()).temas.single.titulo, 'Beach vocabulary');
  });

  test('Una carpeta entera (con subcarpetas) y recibirla dos veces no pisa nada', () async {
    final arbol = await yo.arbol();
    final b2 = arbol.carpetasEn('ing', null).single;
    final bytes = await (await crearPaquete(
      arbol: arbol,
      servicio: yo.servicio,
      asignatura: ingles,
      carpetaId: b2.id,
      carpetaSalida: () async => yo.raiz,
    ))
        .readAsBytes();
    expect(revisarPaquete(bytes).descripcion, startsWith('2 carpetas · 1 tema · 3 archivos'));
    for (var i = 0; i < 2; i++) {
      await importarPaquete(bytes, const Sitio(asignaturaId: 'eng'), repo: companero.repo, servicio: companero.servicio);
    }
    final suyo = await companero.arbol();
    expect(suyo.carpetas, hasLength(4));
    expect(suyo.carpetasEn('eng', null).map((c) => c.nombre), ['Bloque 2', 'Bloque 2']);
    final bloque = suyo.carpetasEn('eng', null).first;
    expect(suyo.carpetasEn('eng', bloque.id).single.nombre, 'Listening');
    expect(suyo.archivos, hasLength(6));
    expect(() => revisarPaquete(Uint8List.fromList(utf8.encode('hola'))), throwsA(isA<PaqueteInvalido>()));
  });

  test('Pasar un paquete por la red (QR)', () async {
    final arbol = await yo.arbol();
    final f = await crearPaquete(
      arbol: arbol,
      servicio: yo.servicio,
      asignatura: ingles,
      temaId: arbol.temas.single.id,
      carpetaSalida: () async => yo.raiz,
    );
    final servidor = ServidorPaquete(f, nombre: 'Beach vocabulary', de: 'Lucía');
    final conexion = await servidor.abrir(soloEsteAparato: true);
    final leida = ConexionSinc.leer(conexion.qr)!;
    expect((leida.esPaquete, leida.paquete, leida.nombre), (true, 'Beach vocabulary', 'Lucía'));
    final entregas = servidor.entregas.first;
    final bytes = await descargarPaquete(leida);
    expect(revisarPaquete(bytes).archivos, 2);
    expect(await entregas, 1);
    await servidor.dispose();
  });

  test('Sincronizar dos aparatos también pasa los archivos de Apuntes', () async {
    // El compañero es "mi otro aparato" (el PC): tiene un archivo suyo.
    await companero.servicio.guardar([texto('apuntes-pc.txt', 'hecho en el PC')], const Sitio(asignaturaId: 'fis'));
    final servidor = ServidorSinc(companero.db, PrefsFalsas(), archivos: AlmacenArchivosApuntes(companero.repo, companero.servicio));
    final conexion = await servidor.abrir(soloEsteAparato: true);
    final enElPc = servidor.resultados.first;
    final progreso = <(int, int)>[];
    final r = await Sincronizacion.conectar(
      conexion,
      yo.db,
      PrefsFalsas(),
      archivos: AlmacenArchivosApuntes(yo.repo, yo.servicio),
      alProgreso: (h, t) => progreso.add((h, t)),
    );
    expect(r.archivos, 1); // el del PC
    expect((await enElPc).archivos, 3); // los míos
    expect(progreso.last, (4, 4));
    for (final aparato in [yo, companero]) {
      final archivos = await aparato.repo.verArchivos().first;
      expect(archivos, hasLength(4));
      for (final a in archivos) {
        expect(await aparato.servicio.tieneContenido(a), isTrue, reason: a.nombreCompleto);
      }
    }
    expect(r.descripcion, contains('1 archivo'));
    await servidor.dispose();
  });
}
