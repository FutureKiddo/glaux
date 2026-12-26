import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'config/app_info.dart';
import 'core/reloj.dart';
import 'features/bienvenida/bienvenida_page.dart';
import 'features/perfil/perfil_provider.dart';
import 'navegacion.dart';
import 'theme/ajustes_tema.dart';
import 'theme/colores_comfy.dart';
import 'theme/marmol.dart';
import 'theme/tema_app.dart';
import 'escritorio/marco.dart';
import 'escritorio/ventana.dart';

/// Qué tema toca ahora (claro u oscuro). Solo avisa cuando cambia de verdad,
/// no cada vez que avanza el reloj.
final modoTemaActualProvider = Provider<ThemeMode>(
  (ref) => ref.watch(ajustesTemaProvider).temaPara(ref.watch(ahoraProvider)),
);

/// La app: temas claro y oscuro, idioma español y pantalla inicial.
class AppEstudios extends ConsumerWidget {
  const AppEstudios({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // En Windows con Mica, el fondo deja ver un poco el escritorio (translúcido).
    final mica = ref.watch(usarMicaProvider);
    // Glaux tiene un solo aspecto: Mármol (negro, paneles grises, píldoras blancas).
    ThemeData tema(Brightness b) {
      final t = construirTema(coloresMarmol);
      if (!mica) return t;
      final fondo = t.scaffoldBackgroundColor.withValues(alpha: 0.78);
      return t.copyWith(
        scaffoldBackgroundColor: fondo,
        canvasColor: fondo,
        appBarTheme: t.appBarTheme.copyWith(backgroundColor: Colors.transparent),
      );
    }

    return MaterialApp(
      title: kNombreApp,
      debugShowCheckedModeBanner: false,
      navigatorKey: claveNavegador,
      theme: tema(Brightness.dark),
      darkTheme: tema(Brightness.dark),
      themeMode: ThemeMode.dark,
      locale: const Locale('es', 'ES'),
      supportedLocales: const [Locale('es', 'ES')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Iconos de la barra de estado oscuros de día y claros de noche, y el
      // tamaño del texto elegido en Ajustes (encima del que tenga Android).
      // El tamaño del texto elegido, y en tablet y ordenador el marco: barra
      // lateral, barra de título (Windows), atajos de teclado y soltar archivos.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final escala = ref.watch(ajustesTemaProvider.select((a) => a.tamanoTexto.escala));
        return MediaQuery(
          data: escala == 1 ? mq : mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(16) / 16 * escala)),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: estiloBarras(Theme.of(context).brightness),
            child: MarcoApp(child: child!),
          ),
        );
      },
      home: const Inicio(),
    );
  }
}

/// Muestra la pantalla de carga y después la bienvenida (primera vez) o la app.
class Inicio extends ConsumerStatefulWidget {
  const Inicio({super.key});

  @override
  ConsumerState<Inicio> createState() => _InicioState();
}

class _InicioState extends ConsumerState<Inicio> {
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _cargando = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final completada = ref.watch(perfilProvider.select((p) => p.bienvenidaCompletada));
    final (clave, pantalla) = _cargando
        ? ('carga', const PantallaCarga())
        : completada
            ? ('app', const Navegacion())
            : ('bienvenida', const BienvenidaPage());

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      child: KeyedSubtree(key: ValueKey(clave), child: pantalla),
    );
  }
}

/// Pantalla de carga con el icono y el nombre de la app.
class PantallaCarga extends StatelessWidget {
  const PantallaCarga({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // El búho de Glaux (assets/glaux.png, herramientas/icono_glaux.py).
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset('assets/glaux.png', width: 104, height: 104, filterQuality: FilterQuality.medium),
              ),
              const SizedBox(height: 20),
              Text(kNombreApp, style: context.textos.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'Tu app de estudios',
                style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
