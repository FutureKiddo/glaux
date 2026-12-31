package com.nocheconfy.glaux

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import es.antonborri.home_widget.HomeWidgetLaunchIntent

class MainActivity : FlutterActivity() {
    companion object {
        /** Texto compartido desde otra app (lo manda CompartirActivity). */
        const val ACCION_COMPARTIR = "com.nocheconfy.glaux.COMPARTIR"
        const val ACCION_ARCHIVOS = "com.nocheconfy.glaux.ARCHIVOS"

        /** ¿Abre la app la alarma del Pomodoro? (el aviso lleva "alarma" de destino, lib/core/avisos.dart) */
        fun esAlarma(intent: Intent?): Boolean =
            intent?.action == "SELECT_NOTIFICATION" &&
                intent.getStringExtra("payload").let { it == "alarma" || it == "alarma_prueba" }
    }

    private var canalCompartir: MethodChannel? = null
    private var bloqueoMulticast: android.net.wifi.WifiManager.MulticastLock? = null

    /** Texto compartido al abrir la app, hasta que la parte Dart lo pida. */
    private var textoPendiente: String? = null
    private var archivosPendientes: List<String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        pantallaDeElysium(intent)
        textoPendiente = textoCompartido(intent)
        recibirArchivos(intent)
        if (esAlarma(intent)) mostrarSobreBloqueo(true)
        super.onCreate(savedInstanceState)
        Atajos.publicar(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // La mudanza de la Glaux de antes (com.nocheconfy.app_estudios) a esta (mudanza/MudanzaGlaux.kt).
        com.nocheconfy.glaux.mudanza.MudanzaGlaux.registrar(this, flutterEngine.dartExecutor.binaryMessenger)

        // Entrar en la casa con Elysium Móvil, sin escribir el código (Casa.kt).
        Casa.registrar(this, flutterEngine.dartExecutor.binaryMessenger)

        // Los widgets de Elysium: después de guardar los datos de los widgets, la parte Dart los manda (Elysium.kt).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/elysium")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "enviar" -> {
                        Elysium.enviarTodo(applicationContext)
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }

        // Sincronización automática: sin este bloqueo, la Wi-Fi tira los mensajes "a todos" (lib/datos/sinc_automatica.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/red")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "bloquearMulticast" -> {
                        val wifi = applicationContext.getSystemService(android.content.Context.WIFI_SERVICE) as android.net.wifi.WifiManager
                        val bloqueo = bloqueoMulticast ?: wifi.createMulticastLock("glaux").apply { setReferenceCounted(false) }
                        bloqueoMulticast = bloqueo
                        if (!bloqueo.isHeld) bloqueo.acquire()
                        resultado.success(null)
                    }
                    "soltarMulticast" -> {
                        bloqueoMulticast?.takeIf { it.isHeld }?.release()
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }

        // Canal para que la parte Dart pregunte por el icono (lib/core/icono_app.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/icono")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "disponible" -> resultado.success(IconoApp.disponible(this))
                    "actualizar" -> {
                        IconoApp.actualizar(this)
                        IconoApp.programar(this)
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }
        // Silencio en clase, "No molestar" en el Pomodoro y la notificación de la clase (lib/core/silencio.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/silencio")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "actualizar" -> {
                        Silencio.actualizarClase(this)
                        com.nocheconfy.glaux.widgets.NotificacionClase.actualizar(this)
                        com.nocheconfy.glaux.widgets.RelojWidgets.programar(this)
                        resultado.success(null)
                    }
                    "noMolestar" -> {
                        if (llamada.argument<Boolean>("activar") == true) {
                            Silencio.activarNoMolestar(this, llamada.argument<Long>("hasta") ?: System.currentTimeMillis())
                        } else {
                            Silencio.desactivarNoMolestar(this)
                        }
                        resultado.success(null)
                    }
                    "permisoNoMolestar" -> resultado.success(Silencio.tienePermisoNoMolestar(this))
                    "pedirPermisoNoMolestar" -> {
                        Silencio.pedirPermisoNoMolestar(this)
                        resultado.success(null)
                    }
                    else -> resultado.notImplemented()
                }
            }
        // La alarma del Pomodoro (lib/core/avisos.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/alarma")
            .setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    // Android 14 o más nuevo: salir a pantalla completa es un permiso aparte.
                    "puedePantallaCompleta" -> resultado.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE ||
                            getSystemService(android.app.NotificationManager::class.java).canUseFullScreenIntent(),
                    )
                    "soltarBloqueo" -> {
                        mostrarSobreBloqueo(false)
                        resultado.success(null)
                    }
                    // La alarma la suena la app (AlarmaPomodoro.kt), para que se oiga en silencio.
                    "programar" -> {
                        AlarmaPomodoro.programar(
                            this,
                            llamada.argument<Int>("id") ?: AlarmaPomodoro.ID_AVISO,
                            llamada.argument<Number>("cuando")?.toLong() ?: 0L,
                            llamada.argument<String>("titulo") ?: "",
                            llamada.argument<String>("texto") ?: "",
                            llamada.argument<String>("destino") ?: "alarma",
                        )
                        resultado.success(null)
                    }
                    "cancelarPendientes" -> {
                        AlarmaPomodoro.cancelarPendientes(this)
                        resultado.success(null)
                    }
                    "sonar" -> {
                        AlarmaPomodoro.sonar(
                            this,
                            llamada.argument<String>("titulo") ?: "",
                            llamada.argument<String>("texto") ?: "",
                            llamada.argument<String>("destino") ?: "alarma",
                        )
                        resultado.success(null)
                    }
                    "parar" -> {
                        AlarmaPomodoro.parar(this)
                        resultado.success(null)
                    }
                    "sonando" -> resultado.success(AlarmaPomodoro.sonando)
                    else -> resultado.notImplemented()
                }
            }
        // Compartir: recibir texto de otras apps y mandar texto a otras apps (lib/core/compartir.dart).
        canalCompartir = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "glaux/compartir").apply {
            setMethodCallHandler { llamada, resultado ->
                when (llamada.method) {
                    "archivosIniciales" -> {
                        resultado.success(archivosPendientes)
                        archivosPendientes = null
                    }
                    "textoInicial" -> {
                        resultado.success(textoPendiente)
                        textoPendiente = null
                    }
                    // Llevar los hábitos a Ethia (antes Kosmia, con el paquete com.nocheconfy.kosmia).
                    // Primero se prueba Ethia y, si no está, la Kosmia de antes. "traer": la app los recibe
                    // (su hoja «Traer N hábitos de Glaux»); "abrir": es de antes de eso, así que solo se abre
                    // (los hábitos van por el portapapeles); "falta": no está ninguna de las dos.
                    "llevarAEthia" -> {
                        fun traer(d: AppDeHabitos.Destino) = Intent(d.accion).setPackage(d.paquete)
                        val destino = AppDeHabitos.elegir { traer(it).resolveActivity(packageManager) != null }
                        val enviado = destino != null && try {
                            startActivity(
                                traer(destino)
                                    .putExtra(Intent.EXTRA_TEXT, llamada.argument<String>("json"))
                                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                            )
                            true
                        } catch (_: android.content.ActivityNotFoundException) {
                            false
                        }
                        resultado.success(
                            when {
                                enviado -> "traer"
                                lanzadorDeHabitos() != null -> "abrir"
                                else -> "falta"
                            },
                        )
                    }
                    "abrirEthia" -> {
                        val abrir = lanzadorDeHabitos()
                        if (abrir != null) startActivity(abrir.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        resultado.success(abrir != null)
                    }
                    "compartirTexto" -> {
                        val enviar = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, llamada.argument<String>("texto"))
                        }
                        startActivity(Intent.createChooser(enviar, llamada.argument<String>("titulo") ?: "Compartir"))
                        resultado.success(null)
                    }
                    "compartirImagen" -> {
                        val bytes = llamada.argument<ByteArray>("bytes")
                        val nombre = llamada.argument<String>("nombre") ?: "glaux.png"
                        if (bytes == null) {
                            resultado.success(false)
                        } else {
                            val carpeta = java.io.File(cacheDir, "compartir").apply { mkdirs() }
                            val archivo = java.io.File(carpeta, nombre).apply { writeBytes(bytes) }
                            val uri = androidx.core.content.FileProvider.getUriForFile(this@MainActivity, "$packageName.archivos", archivo)
                            val enviar = Intent(Intent.ACTION_SEND).apply {
                                type = "image/png"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(enviar, llamada.argument<String>("titulo") ?: "Compartir"))
                            resultado.success(true)
                        }
                    }
                    "compartirArchivo" -> {
                        // Se copia con su nombre de verdad (no "<id>.pdf") y se comparte.
                        val origen = llamada.argument<String>("ruta")?.let { java.io.File(it) }
                        val nombre = llamada.argument<String>("nombre") ?: origen?.name ?: "archivo"
                        if (origen == null || !origen.exists()) {
                            resultado.success(false)
                        } else {
                            val carpeta = java.io.File(cacheDir, "compartir").apply { mkdirs() }
                            val copia = java.io.File(carpeta, nombre.replace(Regex("[\\/:*?\"<>|]"), "_"))
                            origen.copyTo(copia, overwrite = true)
                            val uri = androidx.core.content.FileProvider.getUriForFile(this@MainActivity, "$packageName.archivos", copia)
                            val enviar = Intent(Intent.ACTION_SEND).apply {
                                type = llamada.argument<String>("mime") ?: "application/octet-stream"
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(enviar, llamada.argument<String>("titulo") ?: "Compartir"))
                            resultado.success(true)
                        }
                    }
                    "guardarImagen" -> {
                        val bytes = llamada.argument<ByteArray>("bytes")
                        val nombre = llamada.argument<String>("nombre") ?: "glaux.png"
                        resultado.success(bytes != null && guardarEnGaleria(bytes, nombre))
                    }
                    "copiaDisponible" ->
                        resultado.success(android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q)
                    "guardarCopia" -> {
                        val texto = llamada.argument<String>("texto")
                        val nombre = llamada.argument<String>("nombre") ?: "glaux-copia.json"
                        val guardar = llamada.argument<Int>("guardar") ?: 4
                        // Fuera del hilo principal: la copia puede ocupar unos cuantos MB.
                        Thread {
                            val ok = texto != null && guardarCopia(texto, nombre, guardar)
                            runOnUiThread { resultado.success(ok) }
                        }.start()
                    }
                    else -> resultado.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        pantallaDeElysium(intent)
        if (esAlarma(intent)) mostrarSobreBloqueo(true)
        super.onNewIntent(intent)
        recibirArchivos(intent)
        textoCompartido(intent)?.let { texto ->
            val canal = canalCompartir
            if (canal != null) canal.invokeMethod("compartido", texto) else textoPendiente = texto
        }
    }

    /** Cómo abrir la app de hábitos que haya (Ethia o, si no, Kosmia), o null si no hay ninguna. */
    private fun lanzadorDeHabitos(): Intent? =
        AppDeHabitos.destinos.firstNotNullOfOrNull { packageManager.getLaunchIntentForPackage(it.paquete) }

    /**
     * Elysium abre la app con «elysium.pantalla» (Elysium.kt). En la versión normal pasa por
     * LanzadorActivity, que ya lo convierte; en la de pruebas el icono es esta actividad y
     * llega aquí: se convierte en el mismo enlace glaux://ruta que usan los widgets.
     */
    private fun pantallaDeElysium(intent: Intent?) {
        val ruta = Elysium.rutaDe(intent) ?: return
        intent?.apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
            data = Uri.parse("glaux://$ruta")
            removeExtra("elysium.pantalla")
        }
    }

    /**
     * Encima de la pantalla de bloqueo, con la pantalla encendida, solo mientras
     * suena la alarma: al pararla, la parte Dart llama a "soltarBloqueo" y la app
     * vuelve a quedar detrás del bloqueo (nadie puede curiosear tus cosas).
     */
    private fun mostrarSobreBloqueo(si: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(si)
            setTurnScreenOn(si)
        } else {
            @Suppress("DEPRECATION")
            val banderas = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (si) window.addFlags(banderas) else window.clearFlags(banderas)
        }
        if (si) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    /** Guarda una imagen en Imágenes/Glaux (Android 10 o más nuevo). */
    private fun guardarEnGaleria(bytes: ByteArray, nombre: String): Boolean {
        if (android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.Q) return false
        return runCatching {
            val valores = android.content.ContentValues().apply {
                put(android.provider.MediaStore.Images.Media.DISPLAY_NAME, nombre)
                put(android.provider.MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(android.provider.MediaStore.Images.Media.RELATIVE_PATH, "Pictures/Glaux")
            }
            val uri = contentResolver.insert(android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI, valores)
                ?: return false
            contentResolver.openOutputStream(uri)?.use { it.write(bytes) } ?: return false
            true
        }.getOrDefault(false)
    }

    /**
     * Guarda una copia automática en Descargas/Glaux (Android 10 o más nuevo) y
     * borra las automáticas más viejas, dejando las [guardar] últimas.
     * Los archivos de Descargas no se borran al desinstalar la app.
     */
    private fun guardarCopia(texto: String, nombre: String, guardar: Int): Boolean {
        if (android.os.Build.VERSION.SDK_INT < android.os.Build.VERSION_CODES.Q) return false
        val descargas = android.provider.MediaStore.Downloads.EXTERNAL_CONTENT_URI
        return runCatching {
            val valores = android.content.ContentValues().apply {
                put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, nombre)
                put(android.provider.MediaStore.MediaColumns.MIME_TYPE, "application/json")
                put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, "Download/Glaux")
            }
            val uri = contentResolver.insert(descargas, valores) ?: return false
            contentResolver.openOutputStream(uri)?.use { it.write(texto.toByteArray(Charsets.UTF_8)) } ?: return false
            // Las automáticas más viejas (solo se ven las que ha creado la app).
            val viejas = mutableListOf<android.net.Uri>()
            contentResolver.query(
                descargas,
                arrayOf(android.provider.MediaStore.MediaColumns._ID),
                "${android.provider.MediaStore.MediaColumns.RELATIVE_PATH} LIKE ? AND " +
                    "${android.provider.MediaStore.MediaColumns.DISPLAY_NAME} LIKE ?",
                // Solo se ven las que ha creado esta app (las de Lucero, en Download/Lucero, se quedan).
                arrayOf("Download/Glaux%", "glaux-copia-auto-%"),
                "${android.provider.MediaStore.MediaColumns.DATE_ADDED} DESC",
            )?.use { c ->
                var i = 0
                while (c.moveToNext()) {
                    if (i++ >= guardar) viejas += android.content.ContentUris.withAppendedId(descargas, c.getLong(0))
                }
            }
            for (v in viejas) runCatching { contentResolver.delete(v, null, null) }
            true
        }.getOrDefault(false)
    }

    /**
     * Copia los archivos que llegan por "Compartir" a la caché (recibidos/) y le
     * pasa las rutas a Flutter, que pregunta dónde guardarlos en Apuntes.
     */
    private fun recibirArchivos(intent: Intent?) {
        if (intent?.action != ACCION_ARCHIVOS) return
        val clip = intent.clipData ?: return
        val uris = (0 until clip.itemCount).mapNotNull { clip.getItemAt(it).uri }
        Thread {
            val carpeta = java.io.File(cacheDir, "recibidos").apply { mkdirs() }
            val rutas = uris.mapNotNull { uri ->
                runCatching {
                    val nombre = nombreDe(uri).replace(Regex("[\\\\/:*?\"<>|]"), "_")
                    val destino = java.io.File(carpeta, "${System.currentTimeMillis()}_$nombre")
                    contentResolver.openInputStream(uri)?.use { entrada ->
                        destino.outputStream().use { entrada.copyTo(it) }
                    } ?: return@runCatching null
                    // Sin la marca de tiempo, para que Flutter vea el nombre de verdad.
                    val limpio = java.io.File(carpeta, nombre).also { if (it.exists()) it.delete() }
                    if (destino.renameTo(limpio)) limpio.absolutePath else destino.absolutePath
                }.getOrNull()
            }
            runOnUiThread {
                if (rutas.isEmpty()) return@runOnUiThread
                val canal = canalCompartir
                if (canal != null) canal.invokeMethod("archivos", rutas) else archivosPendientes = rutas
            }
        }.start()
    }

    /** El nombre del archivo (lo da la app que lo comparte). */
    private fun nombreDe(uri: android.net.Uri): String {
        contentResolver.query(uri, arrayOf(android.provider.OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst() && !c.isNull(0)) return c.getString(0)
        }
        return uri.lastPathSegment?.substringAfterLast('/') ?: "archivo"
    }

    private fun textoCompartido(intent: Intent?): String? =
        if (intent?.action == ACCION_COMPARTIR) intent.getStringExtra(Intent.EXTRA_TEXT) else null

    /** Al salir de la app: pone el icono que toca (sol/luna y color) y programa el siguiente cambio. */
    override fun onStop() {
        super.onStop()
        IconoApp.actualizar(this)
        IconoApp.programar(this)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        Casa.soltar()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
