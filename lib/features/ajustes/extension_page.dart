// Ajustes › Extensión del navegador (solo en el ordenador): emparejar Lucero
// Enfoque, la extensión que bloquea las webs que distraen durante el Pomodoro.
// Habla con Lucero por el puente de datos/puente_navegador.dart.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../core/formato.dart';
import '../../datos/puente_navegador.dart';
import '../../theme/colores_comfy.dart';

/// Dónde está la extensión: junto a Lucero (la pone el instalador de Windows).
Directory? carpetaExtension() {
  final junto = Directory('${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}extension');
  return junto.existsSync() ? junto : null;
}

class ExtensionPage extends ConsumerWidget {
  const ExtensionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final puente = ref.watch(puenteNavegadorProvider);
    final carpeta = carpetaExtension();

    return ConAurora(
      child: Scaffold(
        appBar: AppBar(title: const Text('Extensión del navegador')),
        // Se redibuja cuando la extensión habla, se empareja o se desconecta.
        body: ListenableBuilder(
          listenable: Listenable.merge([puente.ultimaVez, puente.codigo]),
          builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Tarjeta(
              color: c.tarjetaClases.fondo,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconoEnForma(
                    icono: Symbols.shield_lock_rounded,
                    color: c.tarjetaClases.fondo,
                    fondo: c.tarjetaClases.texto,
                    tamano: 52,
                    lobulos: 12,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Glaux Enfoque', style: textoGrande(context).copyWith(fontSize: 26, color: c.tarjetaClases.texto)),
                        const SizedBox(height: 6),
                        Text(
                          'Mientras haces un Pomodoro, bloquea las webs que te distraen (YouTube, TikTok, Instagram…). '
                          'Cada Pomodoro se guarda en Glaux y lo ves también en el móvil.',
                          style: context.textos.bodyMedium!.copyWith(color: c.tarjetaClases.texto),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ---------- Estado ----------
            ValueListenableBuilder<DateTime?>(
              valueListenable: puente.ultimaVez,
              builder: (context, ultima, _) {
                final conectada = ultima != null && DateTime.now().difference(ultima) < const Duration(minutes: 3);
                final (icono, titulo, texto) = !puente.abierto
                    ? (
                        Symbols.error_rounded,
                        'No disponible',
                        'Glaux no ha podido abrir la conexión con el navegador. ¿Tienes Glaux abierto dos veces?',
                      )
                    : conectada
                        ? (Symbols.check_circle_rounded, 'Conectada', 'La extensión está hablando con Glaux.')
                        : puente.emparejado
                            ? (
                                Symbols.schedule_rounded,
                                'Emparejada',
                                ultima == null
                                    ? 'Se conectará sola en cuanto abras el navegador.'
                                    : 'Última vez: ${fechaCorta(ultima)} a las ${hora(ultima.hour * 60 + ultima.minute)}.',
                              )
                            : (Symbols.link_off_rounded, 'Sin conectar', 'Instala la extensión y escribe el código de abajo.');
                return Tarjeta(
                  child: Row(
                    children: [
                      Icon(icono, fill: 1, color: conectada ? c.acentoTexto : c.textoSecundario, size: 30),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(titulo, style: context.textos.titleMedium),
                            Text(texto, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            // ---------- Código ----------
            Tarjeta(
              child: Column(
                children: [
                  Text('Tu código', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                  const SizedBox(height: 6),
                  ValueListenableBuilder<String>(
                    valueListenable: puente.codigo,
                    builder: (context, codigo, _) => SelectableText(
                      '${codigo.substring(0, 3)} ${codigo.substring(3)}',
                      style: numeroGrande(context).copyWith(fontSize: 48, letterSpacing: 4),
                      semanticsLabel: 'Código ${codigo.split('').join(' ')}',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'En la extensión: pestaña «Ajustes» › «Conectar con Glaux»; en Elysium: «Conexiones». '
                    'Sirve una vez; después se conecta sola.',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<String>(
                    valueListenable: puente.codigo,
                    builder: (context, codigo, _) => FilledButton.tonalIcon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: codigo));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Código copiado: pégalo en la extensión o en Elysium')),
                        );
                      },
                      icon: const Icon(Symbols.content_copy_rounded),
                      label: const Text('Copiar el código'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            // ---------- Cómo instalarla ----------
            const TituloSeccion('Cómo instalarla'),
            Tarjeta(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Paso(1, 'Abre las extensiones de tu navegador: brave://extensions, chrome://extensions, '
                      'edge://extensions u opera://extensions.'),
                  const _Paso(2, 'Activa el «Modo de desarrollador» (arriba a la derecha; en Opera, arriba).'),
                  const _Paso(3, 'Pulsa «Cargar descomprimida» y elige la carpeta de la extensión.'),
                  if (carpeta != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => Process.run('explorer.exe', [carpeta.path]),
                          icon: const Icon(Symbols.folder_open_rounded),
                          label: const Text('Abrir la carpeta'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: carpeta.path));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ruta copiada')));
                          },
                          icon: const Icon(Symbols.content_copy_rounded),
                          label: const Text('Copiar la ruta'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (puente.emparejado) ...[
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    await puente.olvidar();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Desconectada. Para volver, escribe un código nuevo en la extensión.')),
                      );
                    }
                  },
                  icon: const Icon(Symbols.link_off_rounded),
                  label: const Text('Desconectar la extensión'),
                ),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso(this.numero, this.texto);

  final int numero;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconoEnForma(
            icono: switch (numero) { 1 => Symbols.counter_1_rounded, 2 => Symbols.counter_2_rounded, _ => Symbols.counter_3_rounded },
            color: c.sobreAcento,
            fondo: c.acento,
            tamano: 30,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: context.textos.bodyMedium)),
        ],
      ),
    );
  }
}
