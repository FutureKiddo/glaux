import java.util.Properties
import java.util.Base64

plugins {
    id("com.android.application")
    // Para los widgets de la pantalla de inicio (Jetpack Glance usa Compose).
    id("org.jetbrains.kotlin.plugin.compose")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Nombre de la app (el que sale debajo del icono). No se escribe aquí:
// se lee de lib/config/app_info.dart para tener UN único sitio donde cambiarlo.
val nombreApp: String = run {
    val archivo = file("../../lib/config/app_info.dart")
    // Solo la línea de código real (empieza por "const String"), no los comentarios.
    val patron = Regex("""(?m)^\s*const\s+String\s+kNombreApp\s*=\s*(['"])(.*?)\1\s*;""")
    val encontrado = patron.find(archivo.readText(Charsets.UTF_8))
    // En los recursos de Android el apóstrofo hay que escaparlo (L'agenda → L\'agenda).
    (encontrado?.groupValues?.get(2) ?: "App").replace("'", "\\'")
}

// Clave con la que se firma la versión final (android/key.properties, fuera
// del código). La original y una copia están en ~/Claves/Lucero (tu carpeta personal).
val claveLucero = Properties().apply {
    val archivo = rootProject.file("key.properties")
    if (archivo.exists()) archivo.inputStream().use { load(it) }
}

// La versión PUENTE (2.2.1): la última con el paquete de antes (com.nocheconfy.app_estudios), solo
// para llevar tus datos a la Glaux nueva (com.nocheconfy.glaux). Se compila así:
//   flutter build apk --release --build-name=2.2.1 --build-number=31 -Ppuente=true
// Lleva el ContentProvider de la mudanza (PuenteMudanza.kt) y, cuando la nueva ya se ha llevado
// todo, se queda quieta: ni avisos, ni Wi-Fi, ni internet (lib/datos/mudanza_android.dart).
val puente: Boolean = (project.findProperty("puente") as String?) == "true"

// Solo para las pruebas en el AVD con el Supabase falso (coordinacion/supabase-falso, PGlite):
//   flutter build apk --release --dart-define=ECO_PRUEBA=http://10.0.2.2:54321
// Con eso, Glaux acepta ese servidor (y solo ese) cuando se lo pasa Elysium Móvil «-prueba», en Dart y
// en Kotlin (CasaReglas.servidor). Sale del mismo --dart-define (o de -PecoPrueba=…). Esa APK lleva
// «-prueba» en la versión y no sale nunca del PC. Sin él, vacío: la de verdad solo acepta *.supabase.co.
val ecoPrueba: String = run {
    val defines = (project.findProperty("dart-defines") as String?).orEmpty()
        .split(',').filter { it.isNotBlank() }
        .mapNotNull { runCatching { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }.getOrNull() }
    val valor = ((project.findProperty("ecoPrueba") as String?)
        ?: defines.firstOrNull { it.startsWith("ECO_PRUEBA=") }?.substringAfter('=')).orEmpty().trim()
    require(valor.isEmpty() || Regex("""^http://(10\.0\.2\.2|127\.0\.0\.1|localhost):[0-9]{1,5}$""").matches(valor)) {
        "ECO_PRUEBA solo puede ser http://10.0.2.2:<puerto> (o 127.0.0.1 / localhost)"
    }
    valor
}

android {
    // El paquete del código (Kotlin) es el nuevo en las dos versiones.
    namespace = "com.nocheconfy.glaux"

    signingConfigs {
        if (!claveLucero.isEmpty) {
            create("lucero") {
                storeFile = file(claveLucero.getProperty("storeFile"))
                storePassword = claveLucero.getProperty("storePassword")
                keyAlias = claveLucero.getProperty("keyAlias")
                keyPassword = claveLucero.getProperty("keyPassword")
            }
        }
    }
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Lo necesitan las notificaciones programadas (flutter_local_notifications).
        isCoreLibraryDesugaringEnabled = true
    }

    buildFeatures {
        resValues = true
        compose = true
        buildConfig = true
    }

    defaultConfig {
        // Identificador único de la app en Android: si cambia, Android la trata como otra app
        // distinta. Era com.nocheconfy.app_estudios (Lucero); desde el 25-12-2026 es
        // com.nocheconfy.glaux y los datos se traen con la mudanza (MudanzaGlaux.kt).
        applicationId = if (puente) "com.nocheconfy.app_estudios" else "com.nocheconfy.glaux"
        manifestPlaceholders["puente"] = puente.toString()
        buildConfigField("boolean", "PUENTE", puente.toString())
        buildConfigField("String", "ECO_PRUEBA", "\"$ecoPrueba\"")
        if (ecoPrueba.isNotEmpty()) versionNameSuffix = "-prueba"
        // Android 8.0 o superior (necesario para el icono adaptable).
        minSdk = 26
        // La puente se llama «Glaux (antes)»: mientras estén las dos, no hay dos lechuzas iguales.
        resValue("string", "app_name", if (puente) "$nombreApp (antes)" else nombreApp)
        // Icono que cambia (sol de día, luna de noche). En la versión de
        // pruebas se desactiva (ver buildTypes > debug).
        manifestPlaceholders["iconoDinamico"] = "true"
        resValue("bool", "icono_dinamico", "true")
        targetSdk = flutter.targetSdkVersion
        // Solo las librerías nativas de los procesadores pedidos (--target-platform):
        // ML Kit (el lector de texto) trae las suyas para todos y ocupan mucho.
        (project.findProperty("target-platform") as String?)?.let { plataformas ->
            val abis = plataformas.split(",").mapNotNull {
                mapOf("android-arm64" to "arm64-v8a", "android-arm" to "armeabi-v7a", "android-x64" to "x86_64")[it]
            }
            if (abis.isNotEmpty()) ndk {
                abiFilters.clear() // el plugin de Flutter ya ha puesto todas
                abiFilters += abis
            }
        }
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Librerías nativas comprimidas dentro de la APK (Flutter, PDF, ML Kit, IA):
    // la APK pesa bastante menos para descargarla o mandarla por WhatsApp.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    buildTypes {
        debug {
            // `flutter run` necesita un icono fijo (ver src/debug/AndroidManifest.xml).
            manifestPlaceholders["iconoDinamico"] = "false"
            resValue("bool", "icono_dinamico", "false")
        }
        release {
            // La versión final se firma con la clave propia de Lucero (ver más abajo).
            signingConfig = signingConfigs.getByName(if (claveLucero.isEmpty) "debug" else "lucero")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

// Si falta la clave, la versión final NO se compila: firmada con otra clave no
// se podría instalar encima de la que ya tienes en el móvil.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        if (claveLucero.isEmpty) {
            throw GradleException(
                "Falta android/key.properties (la clave de Lucero). " +
                    "Cópiala desde ~/Claves/Lucero, en tu carpeta personal (ver LEEME.txt).",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Widgets de la pantalla de inicio.
    implementation("androidx.glance:glance-appwidget:1.2.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.10.2")
    // Compartir imágenes (FileProvider).
    implementation("androidx.core:core-ktx:1.13.1")
    // Pruebas en el ordenador de lo que no necesita Android (src/test: el paquete de la mudanza).
    //   android> .\gradlew :app:testDebugUnitTest
    testImplementation("junit:junit:4.13.2")
}
