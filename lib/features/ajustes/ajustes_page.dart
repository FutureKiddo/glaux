import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/expresivo.dart';

import '../../comunes/componentes.dart';
import '../../config/app_info.dart';
import '../../core/datos_ejemplo.dart';
import '../../core/sonidos_ui.dart';
import '../../datos/repositorio.dart';
import '../../core/reloj.dart';
import '../../theme/ajustes_tema.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/seleccion_colores.dart';
import '../../core/avisos.dart';
import '../avisos/avisos_page.dart';
import '../avisos/planificador.dart';
import '../notas/notas_provider.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../bienvenida/bienvenida_page.dart';
import '../habitos/habitos_provider.dart';
import '../horario/asignaturas_page.dart';
import '../horario/dias_sin_clase_page.dart';
import '../horario/horario_provider.dart';
import '../horario/jornada_page.dart';
import '../perfil/imagenes_perfil.dart';
import '../perfil/perfil_provider.dart';
import 'extension_page.dart';
import '../ecosistema/casa_elysium.dart';
import '../ecosistema/eco_provider.dart';
import '../ecosistema/ecosistema_page.dart';
import 'copia_page.dart';
import 'exportar_page.dart';
import '../../core/silencio.dart';
import '../../widgets_android/widgets_android.dart';
import 'tamano_texto.dart';
import '../../core/plataforma.dart';
import 'sinc_page.dart';
import '../../escritorio/ventana.dart';

class AjustesPage extends ConsumerWidget {
  const AjustesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(perfilProvider);
    final tema = ref.watch(ajustesTemaProvider);
    final c = context.colores;
    // Tus apps conectadas: en Android solo con Elysium Móvil (o si ya está conectado, para poder salir).
    final verCasa = !ref.watch(casaPorElysiumProvider) ||
        ref.watch(ecoProvider).conectado ||
        (ref.watch(elysiumListoProvider).value ?? false);

    return ConAurora(child: Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const TituloSeccion('Perfil'),
          _Grupo(children: [
            ListTile(
              leading: const Icon(Symbols.badge_rounded),
              title: const Text('Tu nombre'),
              subtitle: Text(perfil.nombre.isEmpty ? 'Sin nombre' : perfil.nombre),
              trailing: const Icon(Symbols.edit_rounded),
              onTap: () async {
                final nuevo = await showDialog<String>(
                  context: context,
                  builder: (_) => _DialogoNombre(inicial: perfil.nombre),
                );
                if (nuevo != null && nuevo.trim().isNotEmpty) {
                  await ref.read(perfilProvider.notifier).cambiarNombre(nuevo);
                }
              },
            ),
          ]),
          const SizedBox(height: 20),
          const TituloSeccion('Apariencia'),
          _Grupo(children: [
            if (Ventana.activa)
              SwitchListTile(
                secondary: const Icon(Symbols.blur_on_rounded),
                title: const Text('Fondo translúcido'),
                subtitle: const Text('Deja ver un poco el escritorio (Mica de Windows 11)'),
                value: ref.watch(micaProvider),
                onChanged: ref.read(micaProvider.notifier).cambiar,
              ),
            ListTile(
              leading: const Icon(Symbols.format_size_rounded),
              title: const Text('Tamaño del texto'),
              subtitle: Text(tema.tamanoTexto.titulo),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => mostrarTamanoTexto(context),
            ),
            SwitchListTile(
              secondary: const Icon(Symbols.music_note_rounded),
              title: const Text('Sonidos'),
              subtitle: const Text('Un toque de madera al tocar, marcar y terminar una sesión'),
              value: ref.watch(sonidosUiProvider),
              onChanged: ref.read(sonidosUiProvider.notifier).activar,
            ),
          ]),
          // Widgets, silencio y avisos son cosas del móvil (en el PC no hay).
          if (esAndroid) ...[
            const SizedBox(height: 20),
            const TituloSeccion('Widgets'),
            _Grupo(children: [
              SwitchListTile(
                secondary: const Icon(Symbols.wallpaper_rounded),
                title: const Text('Colores de tu fondo de pantalla'),
                subtitle: const Text('Los widgets cogen los colores del fondo (Android 12 o más nuevo)'),
                value: ref.watch(widgetsColoresFondoProvider),
                onChanged: ref.read(widgetsColoresFondoProvider.notifier).cambiar,
              ),
              SwitchListTile(
                secondary: const Icon(Symbols.blur_on_rounded),
                title: const Text('Cristal y cromo'),
                subtitle: const Text('Cristal oscuro con filo y letras de plata, a juego con el resto del móvil'),
                value: ref.watch(widgetsCromoProvider),
                onChanged: ref.read(widgetsCromoProvider.notifier).cambiar,
              ),
            ]),
          ],
          const SizedBox(height: 20),
          const TituloSeccion('Horario'),
          _Grupo(children: [
            ListTile(
              leading: const Icon(Symbols.school_rounded),
              title: const Text('Asignaturas'),
              subtitle: const Text('Cambiar nombre o color, o borrarlas'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AsignaturasPage()),
              ),
            ),
            ListTile(
              leading: const Icon(Symbols.schedule_rounded),
              title: const Text('Horas y recreos'),
              subtitle: const Text('Cuándo empiezan las clases y cuánto duran'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const JornadaPage()),
              ),
            ),
            if (esAndroid)
              SwitchListTile(
                secondary: const Icon(Symbols.vibration_rounded),
                title: const Text('Silenciar el móvil en clase'),
                subtitle: const Text('Vibración de la primera a la última clase; luego vuelve como estaba'),
                value: ref.watch(ajustesSilencioProvider).enClase,
                onChanged: (v) => ref
                    .read(ajustesSilencioProvider.notifier)
                    .cambiar(ref.read(ajustesSilencioProvider).copyWith(enClase: v)),
              ),
            ListTile(
              leading: const Icon(Symbols.event_busy_rounded),
              title: const Text('Días sin clase'),
              subtitle: const Text('Festivos y vacaciones'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DiasSinClasePage()),
              ),
            ),
          ]),
          if (esMovil) ...[
            const SizedBox(height: 20),
            const TituloSeccion('Avisos'),
            _Grupo(children: [
              ListTile(
                leading: const Icon(Symbols.notifications_rounded),
                title: const Text('Notificaciones'),
                subtitle: const Text('Exámenes, tareas para mañana y Pomodoro'),
                trailing: const Icon(Symbols.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AvisosPage()),
                ),
              ),
            ]),
          ],
          // Glaux con Elysium, Ethia, Nemeus... (por internet). En Android solo si está Elysium
          // Móvil, que es quien enlaza la casa (o si ya está conectado, para poder salir).
          if (verCasa || esEscritorio) ...[
            const SizedBox(height: 20),
            const TituloSeccion('Estudio'),
            _Grupo(children: [
              if (verCasa)
                ListTile(
                  leading: const Icon(Symbols.hub_rounded),
                  title: const Text('Tus apps conectadas'),
                  subtitle: Text(ref.watch(ecoProvider).conectado
                      ? 'Conectado como «${ref.watch(ecoProvider).nombre}»'
                      : ref.watch(casaPorElysiumProvider)
                          ? 'Enlaza Glaux con Elysium en el PC y con tus otras apps'
                          : 'Comparte tus tareas y tu horario con Elysium, el bloqueador y tus otras apps'),
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const EcosistemaPage()),
                  ),
                ),
              // En el ordenador: la extensión que bloquea webs durante el Pomodoro
              // (su código de 6 cifras también enlaza Cristal, el programa de escritorio).
              if (esEscritorio)
                ListTile(
                  leading: const Icon(Symbols.shield_lock_rounded),
                  title: const Text('Extensión del navegador'),
                  subtitle: const Text('Bloquea las webs que te distraen mientras haces un Pomodoro. Su código también enlaza Elysium'),
                  trailing: const Icon(Symbols.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ExtensionPage()),
                  ),
                ),
            ]),
          ],
          const SizedBox(height: 20),
          const TituloSeccion('Ayuda'),
          _Grupo(children: [
            ListTile(
              leading: const Icon(Symbols.help_rounded),
              title: const Text('Ver la guía otra vez'),
              subtitle: const Text('Qué puedes hacer con la app, paso a paso'),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BienvenidaPage(soloGuia: true)),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          const TituloSeccion('Datos'),
          _Grupo(children: [
            ListTile(
              leading: const Icon(Symbols.devices_rounded),
              title: const Text('Sincronizar aparatos'),
              subtitle: const Text('Juntar los datos del móvil, la tablet y el PC por Wi-Fi'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SincPage()),
              ),
            ),
            ListTile(
              leading: const Icon(Symbols.backup_rounded),
              title: const Text('Copia de seguridad'),
              subtitle: const Text('Guardar tus datos en un archivo o recuperarlos'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CopiaPage()),
              ),
            ),
            ListTile(
              leading: const Icon(Symbols.swap_vert_rounded),
              title: const Text('Exportar e importar'),
              subtitle: const Text('Solo los hábitos, el horario, las extraescolares… sin borrar lo tuyo'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ExportarPage()),
              ),
            ),
            ListTile(
              leading: Icon(Symbols.delete_forever_rounded, color: Theme.of(context).colorScheme.error),
              title: const Text('Borrar todos los datos'),
              subtitle: const Text('La app quedará como recién instalada'),
              onTap: () => _confirmarBorrado(context, ref),
            ),
          ]),
          // Solo al probar desde el PC (modo depuración): simular la hora.
          if (kDebugMode) ...[
            const SizedBox(height: 20),
            const TituloSeccion('Pruebas', extra: 'solo en depuración'),
            Tarjeta(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Simular la hora en Hoy',
                      style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<HoraSimulada>(
                      showSelectedIcon: false,
                      segments: [
                        for (final h in HoraSimulada.values)
                          ButtonSegment(value: h, label: Text(h.etiqueta, textAlign: TextAlign.center)),
                      ],
                      selected: {ref.watch(horaSimuladaProvider)},
                      onSelectionChanged: (s) => ref.read(horaSimuladaProvider.notifier).elegir(s.first),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await DatosEjemplo.cargarEnBaseDatos(ref.read(repositorioProvider));
                      await DatosEjemplo.cargarPlanificador(ref.read(repositorioProvider));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Horario y tareas de ejemplo cargados')),
                        );
                      }
                    },
                    icon: const Icon(Symbols.dataset_rounded),
                    label: const Text('Cargar horario de ejemplo'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
          Center(
            child: Text(
              '$kNombreApp · versión $kVersionApp\nTus datos se guardan en tus aparatos, nunca en internet.',
              textAlign: TextAlign.center,
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ),
        ],
      ),
    ));
  }

  Future<void> _confirmarBorrado(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Borrar todos los datos?'),
        content: const Text('Se borrará tu nombre y todo lo que hayas guardado en este móvil. '
            'No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(perfilProvider.notifier).borrarTodo();
    await ref.read(imagenesPerfilProvider.notifier).borrarFotos();
    await ref.read(repositorioProvider).borrarTodo();
    // Los ajustes guardados ya se han borrado: que se vuelvan a leer.
    recargarAjustesGuardados(ref);
    ref.invalidate(pomodoroProvider);
    await ref.read(avisosProvider).cancelarPomodoro();
    if (context.mounted) Navigator.of(context).popUntil((ruta) => ruta.isFirst);
  }
}

/// Vuelve a leer todos los ajustes guardados (tras borrarlos o recuperar una copia).
void recargarAjustesGuardados(WidgetRef ref) {
  ref
    ..invalidate(perfilProvider)
    ..invalidate(imagenesPerfilProvider)
    ..invalidate(habitosProvider)
    ..invalidate(seleccionColoresProvider)
    ..invalidate(ajustesTemaProvider)
    ..invalidate(jornadaProvider)
    ..invalidate(ajustesPomodoroProvider)
    ..invalidate(ajustesAvisosProvider)
    ..invalidate(mediaObjetivoProvider);
}

/// Varias opciones agrupadas dentro de una tarjeta.
class _Grupo extends StatelessWidget {
  const _Grupo({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      radio: 24,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: children),
    );
  }
}

class _DialogoNombre extends StatefulWidget {
  const _DialogoNombre({required this.inicial});

  final String inicial;

  @override
  State<_DialogoNombre> createState() => _DialogoNombreState();
}

class _DialogoNombreState extends State<_DialogoNombre> {
  late final _control = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tu nombre'),
      content: TextField(
        controller: _control,
        autofocus: true,
        maxLength: 30,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'Cómo quieres que te llame'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, _control.text), child: const Text('Guardar')),
      ],
    );
  }
}
