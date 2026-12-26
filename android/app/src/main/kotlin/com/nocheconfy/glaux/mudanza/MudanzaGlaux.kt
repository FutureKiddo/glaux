package com.nocheconfy.glaux.mudanza

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.util.Log
import com.nocheconfy.glaux.BuildConfig
import com.nocheconfy.glaux.MainActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * La mudanza vista desde la app (canal "glaux/mudanza", lib/datos/mudanza_android.dart).
 *
 * En la Glaux nueva (com.nocheconfy.glaux): mira si está la de antes, se trae sus datos con el puente
 * (PuenteMudanza.kt, en la de antes) y reinicia la app para leerlos de cero.
 * En la de antes (versión puente): dice si ya se mudó, para enseñar solo «Ya usas Glaux nueva».
 */
object MudanzaGlaux {
    private const val TAG = "MudanzaGlaux"
    private const val PREFS = "glaux_mudanza"
    private const val HECHA = "hecha"
    private const val DESCARTADA = "descartada"
    private const val GUIA = "guiaPendiente"
    private const val ESPERA = "mudanza_espera"

    private val principal = Handler(Looper.getMainLooper())

    fun registrar(activity: Activity, mensajero: BinaryMessenger) {
        val canal = MethodChannel(mensajero, "glaux/mudanza")
        canal.setMethodCallHandler { llamada, resultado ->
            val prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            when (llamada.method) {
                "estado" -> resultado.success(estado(activity))
                "traer" -> Thread({
                    var ultimo = -1L
                    val r = traer(activity) { bytes, total ->
                        if (ultimo < 0 || bytes - ultimo >= 512 * 1024 || bytes >= total) { // no más de un aviso por medio mega
                            ultimo = bytes
                            principal.post { canal.invokeMethod("progreso", mapOf("bytes" to bytes, "total" to total)) }
                        }
                    }
                    principal.post { resultado.success(r) }
                }, "mudanza-traer").start()
                "descartar" -> {
                    prefs.edit().putBoolean(DESCARTADA, true).apply()
                    resultado.success(null)
                }
                "guiaVista" -> {
                    prefs.edit().putBoolean(GUIA, false).apply()
                    resultado.success(null)
                }
                "reiniciar" -> {
                    resultado.success(null)
                    principal.postDelayed({ reiniciar(activity) }, 150)
                }
                "desinstalar" -> {
                    // La de antes, desde la nueva; o esta misma, desde la de antes ya mudada.
                    val paquete = if (BuildConfig.PUENTE) activity.packageName else PuenteMudanza.PAQUETE_VIEJO
                    resultado.success(abrir(activity, Intent(Intent.ACTION_DELETE, Uri.parse("package:$paquete"))))
                }
                "abrirGlauxNueva" -> {
                    val i = activity.packageManager.getLaunchIntentForPackage(PuenteMudanza.PAQUETE_NUEVO)
                    resultado.success(i != null && abrir(activity, i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)))
                }
                else -> resultado.notImplemented()
            }
        }
    }

    private fun abrir(activity: Activity, intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    private fun estado(ctx: Context): Map<String, Any> {
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val pm = ctx.packageManager
        val vieja = when {
            BuildConfig.PUENTE -> "no" // la de antes no busca a nadie
            !instalada(pm, PuenteMudanza.PAQUETE_VIEJO) -> "no"
            pm.resolveContentProvider(PuenteMudanza.AUTORIDAD, 0) == null -> "sinPuente" // la 2.2.0 o antes
            else -> "puente"
        }
        return mapOf(
            "puente" to BuildConfig.PUENTE,
            "mudado" to (BuildConfig.PUENTE && PuenteMudanza.mudado(ctx)),
            "vieja" to vieja,
            "nuevaInstalada" to (BuildConfig.PUENTE && instalada(pm, PuenteMudanza.PAQUETE_NUEVO)),
            "hecha" to prefs.getBoolean(HECHA, false),
            "descartada" to prefs.getBoolean(DESCARTADA, false),
            "guia" to prefs.getBoolean(GUIA, false),
            "tieneDatos" to PaqueteMudanza.tieneDatos(File(ctx.applicationInfo.dataDir)),
        )
    }

    private fun instalada(pm: PackageManager, paquete: String): Boolean = try {
        pm.getPackageInfo(paquete, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    /**
     * 1) Pregunta al puente cuánto hay. 2) Le dice que se retire («mudado»): apaga sus avisos y se cierra.
     * 3) Pide el paquete y lo deja en una carpeta de espera, comprobado. 4) Lo pone en su sitio.
     * Si algo falla antes del paso 4, el puente vuelve a como estaba («volver») y aquí no cambia nada.
     */
    private fun traer(ctx: Context, alAvanzar: (Long, Long) -> Unit): Map<String, Any?> {
        val raiz = File(ctx.applicationInfo.dataDir)
        val espera = File(raiz, ESPERA)
        val puente = Uri.parse("content://${PuenteMudanza.AUTORIDAD}")
        val cr = ctx.contentResolver
        var retirada = false
        return try {
            val info: Bundle = cr.call(puente, "estado", null, null) ?: return fallo("La Glaux de antes no contesta.")
            val total = info.getLong("bytes")
            val libre = raiz.usableSpace
            if (libre in 1 until total + 50L * 1024 * 1024) {
                return fallo("No hay sitio en el móvil: hacen falta ${total / 1048576 + 50} MB libres.")
            }
            cr.call(puente, "mudado", null, null)
            retirada = true
            Thread.sleep(1500) // a que la de antes se cierre del todo
            val entrada = cr.openInputStream(Uri.withAppendedPath(puente, "todo.zip")) ?: throw IllegalStateException("sin paquete")
            val r = entrada.use { PaqueteMudanza.leer(it, espera) { leidos -> alAvanzar(leidos, total) } }
            PaqueteMudanza.colocar(espera, raiz)
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putBoolean(HECHA, true)
                .putBoolean(GUIA, true)
                .putLong("cuando", System.currentTimeMillis())
                .commit()
            mapOf("ok" to true, "archivos" to r.archivos, "bytes" to r.bytes)
        } catch (e: Exception) {
            Log.e(TAG, "La mudanza no salió", e)
            espera.deleteRecursively()
            if (retirada) {
                try {
                    cr.call(puente, "volver", null, null)
                } catch (e2: Exception) {
                    Log.e(TAG, "El puente no pudo volver", e2)
                }
            }
            fallo(
                when (e) {
                    is SecurityException -> "La Glaux de antes no deja pasar los datos (¿está firmada con otra clave?)."
                    is PaqueteMudanza.PaqueteRoto -> "Los datos llegaron incompletos (${e.message}). No se ha cambiado nada: vuelve a probar."
                    else -> "No se pudieron traer los datos (${e.message ?: e.javaClass.simpleName}). No se ha cambiado nada."
                },
            )
        }
    }

    private fun fallo(motivo: String) = mapOf("ok" to false, "motivo" to motivo)

    /** Reinicia la app (otro proceso la vuelve a abrir): así nada se queda con los ajustes de antes en memoria. */
    private fun reiniciar(activity: Activity) {
        val i = Intent(activity, ReinicioActivity::class.java)
            .putExtra(ReinicioActivity.PID, Process.myPid())
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        activity.startActivity(i)
        activity.finishAffinity()
        Runtime.getRuntime().exit(0)
    }
}

/** Va en su propio proceso (":reinicio"): cierra el de la app y la vuelve a abrir. */
class ReinicioActivity : Activity() {
    companion object {
        const val PID = "pid"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val pid = intent.getIntExtra(PID, -1)
        if (pid > 0) Process.killProcess(pid)
        startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK))
        finish()
        Runtime.getRuntime().exit(0)
    }
}
