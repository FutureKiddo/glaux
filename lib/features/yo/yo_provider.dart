import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/repositorio.dart';
import 'modelos.dart';

final _diarioStream = StreamProvider<List<EntradaDiario>>((ref) => ref.watch(repositorioProvider).verDiario());
final _librosStream = StreamProvider<List<Libro>>((ref) => ref.watch(repositorioProvider).verLibros());
final _metasStream = StreamProvider<List<Meta>>((ref) => ref.watch(repositorioProvider).verMetas());

/// Entradas del diario, de la más nueva a la más antigua.
final diarioProvider = Provider<List<EntradaDiario>>((ref) => ref.watch(_diarioStream).value ?? const []);

final librosProvider = Provider<List<Libro>>((ref) => ref.watch(_librosStream).value ?? const []);

/// Metas: primero las que están en curso.
final metasProvider = Provider<List<Meta>>((ref) => ref.watch(_metasStream).value ?? const []);
