/// Nombre de la app. Es el ÚNICO sitio donde tienes que cambiarlo.
///
/// Lo usan el título, la pantalla de carga y la bienvenida. Además,
/// `android/app/build.gradle.kts` lee esta misma línea para poner el nombre
/// que aparece debajo del icono, así que no lo cambies de formato:
/// tiene que seguir siendo `const String kNombreApp = '...';`.
const String kNombreApp = 'Glaux';

/// La versión que se ve en Ajustes. Tiene que ser la de `pubspec.yaml` (sin el
/// número de compilación): lo comprueba test/version_test.dart.
const String kVersionApp = '2.3.0';

/// La firma de lo que escribe Glaux (copias, partes, paquetes, la Wi-Fi y el puente del
/// navegador): el campo 'app'. Antes era 'Lucero': se escribe la nueva y se aceptan las dos.
const String kFirmaApp = 'Glaux';
bool esFirmaGlaux(Object? firma) => firma == kFirmaApp || firma == 'Lucero';

/// La cabecera con la clave de emparejado de la Wi-Fi y del navegador. Se mandan las dos (la vieja,
/// para los aparatos aún sin actualizar) y se acepta cualquiera.
const String kCabeceraClave = 'x-glaux-clave';
const String kCabeceraClaveVieja = 'x-lucero-clave';

/// La clave que trae una petición, venga en la cabecera nueva o en la vieja.
String? claveDe(String? Function(String cabecera) leer) => leer(kCabeceraClave) ?? leer(kCabeceraClaveVieja);

/// Las copias automáticas: glaux-copia-auto-AAAA-MM-DD.json (las de antes, lucero-copia-auto-…).
const String kPrefijoCopiaAuto = 'glaux-copia-auto-';
const String kPrefijoCopiaAutoVieja = 'lucero-copia-auto-';
bool esCopiaAutomatica(String nombre) => nombre.startsWith(kPrefijoCopiaAuto) || nombre.startsWith(kPrefijoCopiaAutoVieja);
