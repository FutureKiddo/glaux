// Copia automática: una vez por semana, al abrir la app, se guarda sola una
// copia de seguridad en Descargas/Glaux (se quedan las 4 últimas). Así, si
// pierdes el móvil o desinstalas la app sin querer, tienes una copia reciente.
import '../config/app_info.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/compartir.dart';
import '../core/preferencias.dart';
import '../core/reloj.dart';
import 'copia_seguridad.dart';
import 'repositorio.dart';
import '../core/plataforma.dart';

/// Cada cuántos días se hace la copia automática.
const diasEntreCopias = 7;

/// Dónde se guardan las copias automáticas en este aparato.
String get dondeCopiasAutomaticas => esIOS ? 'Archivos › En mi iPhone › Glaux' : 'Descargas › Glaux';

/// Cuántas copias automáticas se quedan en Descargas/Glaux.
const copiasGuardadas = 4;

const _claveActiva = 'copia.automatica';
const claveUltimaAutomatica = 'copia.ultimaAutomatica';

/// ¿Toca hacer la copia? (nunca se ha hecho o ya ha pasado una semana).
bool tocaCopiaAutomatica(DateTime? ultima, DateTime ahora) =>
    ultima == null || ahora.difference(ultima) >= const Duration(days: diasEntreCopias);

class CopiaAutomaticaNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_claveActiva) ?? true;

  void cambiar(bool activa) {
    state = activa;
    ref.read(preferenciasProvider).setBool(_claveActiva, activa);
  }
}

final copiaAutomaticaProvider = NotifierProvider<CopiaAutomaticaNotifier, bool>(CopiaAutomaticaNotifier.new);

/// Fecha de la última copia automática (null si no se ha hecho nunca).
DateTime? ultimaCopiaAutomatica(Ref ref) =>
    DateTime.tryParse(ref.read(preferenciasProvider).getString(claveUltimaAutomatica) ?? '');

/// Hace la copia automática si está activada y toca. Devuelve true si la ha hecho.
Future<bool> hacerCopiaAutomaticaSiToca(Ref ref) async {
  if (!ref.read(copiaAutomaticaProvider)) return false;
  final ahora = ref.read(ahoraProvider);
  if (!tocaCopiaAutomatica(ultimaCopiaAutomatica(ref), ahora)) return false;
  final servicio = ref.read(compartirProvider);
  if (!await servicio.copiaDisponible()) return false;
  final prefs = ref.read(preferenciasProvider);
  final texto = await CopiaSeguridad.exportarTexto(ref.read(baseDatosProvider), prefs);
  final ok = await servicio.guardarCopia(
    texto,
    nombre: '$kPrefijoCopiaAuto${DateFormat('yyyy-MM-dd').format(ahora)}.json',
    guardar: copiasGuardadas,
  );
  if (ok) await prefs.setString(claveUltimaAutomatica, ahora.toIso8601String());
  return ok;
}

/// Para lanzar la copia desde un widget (la pantalla principal).
final copiaAutomaticaAccionProvider = Provider<Future<bool> Function()>((ref) => () => hacerCopiaAutomaticaSiToca(ref));
