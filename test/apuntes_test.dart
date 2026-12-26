import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/apuntes/archivos.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/features/temario/modelos.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';

ArchivoNuevo texto(String nombre, String contenido) =>
    ArchivoNuevo(nombre: nombre, bytes: Uint8List.fromList(utf8.encode(contenido)));

void main() {
  test('Nombre y extensión de un archivo', () {
    expect(separarNombre('Vocabulario playa.PDF'), ('Vocabulario playa', 'pdf'));
    expect(separarNombre(r'C:\Users\yo\Descargas\tema 3.docx'), ('tema 3', 'docx'));
    expect(separarNombre('sin extension'), ('sin extension', ''));
    expect(separarNombre('.oculto'), ('.oculto', ''));
    expect(TipoArchivo.de('jpeg'), TipoArchivo.imagen);
    expect(tamanoLegible(2500000), '2,4 MB');
  });

  test('Árbol: rutas, carpetas dentro de carpetas y su contenido', () {
    const carpetas = [
      Carpeta(id: 'b2', asignaturaId: 'ing', nombre: 'Bloque 2'),
      Carpeta(id: 'voc', asignaturaId: 'ing', nombre: 'Vocabulario', padreId: 'b2'),
      Carpeta(id: 'b1', asignaturaId: 'ing', nombre: 'Bloque 1'),
    ];
    const temas = [
      Tema(id: 'playa', asignaturaId: 'ing', carpetaId: 'voc', titulo: 'Playa'),
      Tema(id: 'suelto', asignaturaId: 'ing', titulo: 'Suelto'),
      // Su carpeta se borró: se ve en la asignatura.
      Tema(id: 'huerfano', asignaturaId: 'ing', carpetaId: 'borrada', titulo: 'Huérfano'),
    ];
    const archivos = [
      Archivo(id: 'a1', nombre: 'beach', extension: 'pdf', asignaturaId: 'ing', carpetaId: 'voc', temaId: 'playa'),
      Archivo(id: 'a2', nombre: 'lista', extension: 'pdf', asignaturaId: 'ing', carpetaId: 'b2'),
      Archivo(id: 'a3', nombre: 'suelto', extension: 'jpg'),
    ];
    final arbol = ArbolApuntes(carpetas: carpetas, temas: temas, archivos: archivos);
    expect(arbol.ruta('voc').map((c) => c.nombre), ['Bloque 2', 'Vocabulario']);
    expect(arbol.carpetasEn('ing', null).map((c) => c.id), ['b2', 'b1']);
    expect(arbol.temasEn('ing', null).map((t) => t.id), ['suelto', 'huerfano']);
    expect(arbol.archivosEn('ing', 'b2').map((a) => a.id), ['a2']);
    expect(arbol.archivosDelTema('playa').map((a) => a.id), ['a1']);
    final todo = arbol.contenido('b2');
    expect(todo.carpetas.map((c) => c.id).toSet(), {'b2', 'voc'});
    expect(todo.temas.map((t) => t.id), ['playa']);
    expect(todo.archivos.map((a) => a.id).toSet(), {'a1', 'a2'});
    expect(arbol.porOrdenar.map((a) => a.id), ['a3']);
    expect(arbol.nombreDeSitio(const Sitio(asignaturaId: 'ing', carpetaId: 'voc', temaId: 'playa'), (_) => 'Inglés'),
        'Inglés › Bloque 2 › Vocabulario › Playa');
  });

  test('Guardar archivos: se copian a la app y no se repiten', () async {
    final raiz = Directory.systemTemp.createTempSync('lucero_archivos');
    addTearDown(() => raiz.deleteSync(recursive: true));
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    final servicio = ServicioArchivos(repo, raiz: () async => raiz);
    const sitio = Sitio(asignaturaId: 'ing', carpetaId: 'b2');

    final r1 = await servicio.guardar([texto('lista.txt', 'beach, sand, waves')], sitio);
    expect(r1.guardados, hasLength(1));
    final a = r1.guardados.single;
    expect((a.nombre, a.extension, a.tamano, a.carpetaId), ('lista', 'txt', 18, 'b2'));
    expect(await (await servicio.fichero(a)).readAsString(), 'beach, sand, waves');

    // El mismo contenido con otro nombre: ya lo tenías.
    final guardados = await repo.verArchivos().first;
    final r2 = await servicio.guardar([texto('copia.txt', 'beach, sand, waves'), texto('otra.txt', 'sun')], sitio,
        existentes: guardados);
    expect(r2.guardados.map((x) => x.nombre), ['otra']);
    expect(r2.repetidos, ['copia.txt']);
    expect(r2.descripcion, '1 archivo guardado · 1 ya lo tenías');

    // Borrar y deshacer.
    await repo.borrarApuntes(archivos: [a.id]);
    expect((await repo.verArchivos().first).map((x) => x.id), isNot(contains(a.id)));
    await repo.borrarApuntes(archivos: [a.id], borrar: false);
    expect((await repo.verArchivos().first).map((x) => x.id), contains(a.id));

    // Por dónde vas leyendo.
    await repo.guardarLectura(a.id, pagina: 4, paginas: 9);
    final leido = await repo.archivo(a.id);
    expect((leido!.ultimaPagina, leido.paginas, leido.abiertoEn != null), (4, 9, true));
  });

  test('Carpetas: se crean al final y los temas pueden ir dentro', () async {
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    final b1 = await repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Bloque 1');
    final b2 = await repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Bloque 2');
    await repo.crearCarpeta(asignaturaId: 'ing', padreId: b2, nombre: 'Listening');
    final carpetas = await repo.verCarpetas().first;
    expect(carpetas.where((c) => c.padreId == null).map((c) => (c.nombre, c.orden)), [('Bloque 1', 0), ('Bloque 2', 1)]);
    await repo.anadirTemas('ing', ['Present perfect'], carpetaId: b1);
    expect((await repo.verTemas().first).single.carpetaId, b1);
  });

  test('Marcas de un PDF: se guardan, se leen, se tocan y se borran', () async {
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    const subrayado = Anotacion(
      id: 's1',
      archivoId: 'pdf',
      pagina: 2,
      tipo: TipoAnotacion.subrayado,
      color: 0xFFFFD43B,
      rects: [Rect.fromLTRB(10, 20, 110.04, 32)],
      texto: 'La mitosis',
    );
    const trazo = Anotacion(
      id: 't1',
      archivoId: 'pdf',
      pagina: 2,
      tipo: TipoAnotacion.boli,
      color: 0xFF212529,
      grosor: 2,
      puntos: [Offset(0, 0), Offset(100, 0)],
    );
    await repo.guardarAnotacion(subrayado);
    await repo.guardarAnotacion(trazo);
    await repo.guardarAnotacion(const Anotacion(id: 'otro', archivoId: 'otro', pagina: 1, tipo: TipoAnotacion.boli, color: 0));

    final leidas = await repo.verAnotaciones('pdf').first;
    expect(leidas.map((m) => m.id), unorderedEquals(['s1', 't1']));
    final s = leidas.firstWhere((m) => m.id == 's1');
    // Se guardan redondeadas a una décima de punto.
    expect(s.rects.single, const Rect.fromLTRB(10, 20, 110, 32));
    expect(s.texto, 'La mitosis');
    final t = leidas.firstWhere((m) => m.id == 't1');
    expect(t.puntos, const [Offset(0, 0), Offset(100, 0)]);

    // Tocar: dentro del subrayado y cerca de la línea del trazo, sí; lejos, no.
    expect(s.toca(const Offset(50, 25)), isTrue);
    expect(s.toca(const Offset(50, 60)), isFalse);
    expect(t.toca(const Offset(50, 4), margen: 4), isTrue);
    expect(t.toca(const Offset(50, 30), margen: 4), isFalse);

    await repo.borrarAnotaciones(['s1']);
    expect((await repo.verAnotaciones('pdf').first).map((m) => m.id), ['t1']);
    await repo.borrarAnotaciones(['s1'], borrar: false);
    expect((await repo.verAnotaciones('pdf').first), hasLength(2));
  });
}
