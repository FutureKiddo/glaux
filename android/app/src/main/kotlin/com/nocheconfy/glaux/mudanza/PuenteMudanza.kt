package com.nocheconfy.glaux.mudanza

import android.app.NotificationManager
import android.content.ComponentName
import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.Process
import android.util.Log
import java.io.File
import java.io.FileNotFoundException

/**
 * El puente de la mudanza: solo va en la Glaux de antes (com.nocheconfy.app_estudios, versión 2.2.1,
 * compilada con -Ppuente=true; en la nueva está apagado en el manifiesto).
 *
 * Solo lo puede abrir una app firmada con la misma clave (permiso com.nocheconfy.glaux.permission.MIGRAR,
 * de nivel «signature») y, además, solo la Glaux nueva (com.nocheconfy.glaux).
 *
 *  - call("estado")  → cuántos archivos y bytes hay que llevar, y si ya se mudó.
 *  - call("mudado")  → la de antes se retira: apaga lo que la despierta (avisos, alarmas, el silencio de
 *                      clase, «Compartir → Glaux»), quita sus notificaciones y, si estaba abierta, se
 *                      cierra; al volver a abrirla solo enseña «Ya usas Glaux nueva» (sin internet ni Wi-Fi:
 *                      así no gasta la sesión de Supabase que se lleva la nueva).
 *  - openFile("todo.zip") → el paquete (PaqueteMudanza.escribir), por una tubería: no ocupa sitio.
 *  - call("volver")  → si la mudanza falla a medias, todo vuelve a como estaba.
 */
class PuenteMudanza : ContentProvider() {
    companion object {
        const val PAQUETE_NUEVO = "com.nocheconfy.glaux"
        const val PAQUETE_VIEJO = "com.nocheconfy.app_estudios"
        const val AUTORIDAD = "$PAQUETE_VIEJO.puente"
        const val PREFS = "glaux_puente"
        const val MUDADO = "mudado"
        private const val TAG = "PuenteMudanza"

        /** ¿Esta Glaux (la de antes) ya se mudó a la nueva? Lo mira la app al arrancar. */
        fun mudado(context: Context): Boolean = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(MUDADO, false)

        /** Lo que despierta a la app sin abrirla. Los widgets no se apagan: se quedan quietos y se van al desinstalarla. */
        private val QUE_SE_APAGA = listOf(
            "com.nocheconfy.glaux.CambioIconoReceiver",
            "com.nocheconfy.glaux.ArranqueReceiver",
            "com.nocheconfy.glaux.AlarmaReceiver",
            "com.nocheconfy.glaux.SilencioReceiver",
            "com.nocheconfy.glaux.CompartirActivity",
            "com.nocheconfy.glaux.ReceptorElysium",
            "com.nocheconfy.glaux.widgets.RelojWidgetsReceiver",
            "com.nocheconfy.glaux.widgets.TiempoReceiver",
            "com.nocheconfy.glaux.widgets.ReceptorCambioAlarma",
            "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver",
            "com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver",
            "com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver",
        )

        /** Apaga (o vuelve a encender) lo de [QUE_SE_APAGA]. */
        fun apagar(context: Context, apagar: Boolean) {
            val pm = context.packageManager
            val estado = if (apagar) PackageManager.COMPONENT_ENABLED_STATE_DISABLED else PackageManager.COMPONENT_ENABLED_STATE_DEFAULT
            for (clase in QUE_SE_APAGA) {
                try {
                    pm.setComponentEnabledSetting(ComponentName(context.packageName, clase), estado, PackageManager.DONT_KILL_APP)
                } catch (e: Exception) {
                    Log.w(TAG, "No se pudo cambiar $clase", e) // si alguno no existe en esta versión, se sigue
                }
            }
        }
    }

    override fun onCreate(): Boolean = true

    private fun raiz(): File = File(context!!.applicationInfo.dataDir)

    /** Solo la Glaux nueva (el permiso ya exige la misma firma; esto es por si acaso). */
    private fun comprobarQuienPide() {
        val quien = callingPackage
        if (quien != PAQUETE_NUEVO) throw SecurityException("La mudanza solo es para Glaux ($quien no)")
    }

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle {
        comprobarQuienPide()
        val ctx = context!!
        val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        return when (method) {
            "estado" -> {
                val archivos = PaqueteMudanza.queSeLleva(raiz())
                Bundle().apply {
                    putInt("archivos", archivos.size)
                    putLong("bytes", archivos.sumOf { it.second.length() })
                    putBoolean(MUDADO, prefs.getBoolean(MUDADO, false))
                    putInt("version", 1)
                }
            }
            "mudado" -> {
                prefs.edit().putBoolean(MUDADO, true).putLong("cuando", System.currentTimeMillis()).commit()
                apagar(ctx, true)
                try {
                    ctx.stopService(Intent().setClassName(ctx.packageName, "com.nocheconfy.glaux.AlarmaService"))
                } catch (_: Exception) {
                }
                (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancelAll()
                // Si la app estaba abierta (Flutter, Supabase, la Wi-Fi), se cierra del todo: la nueva espera
                // un poco antes de pedir el paquete, que vuelve a abrir solo este puente.
                Handler(Looper.getMainLooper()).postDelayed({ Process.killProcess(Process.myPid()) }, 400)
                Bundle().apply { putBoolean("ok", true) }
            }
            "volver" -> {
                prefs.edit().putBoolean(MUDADO, false).commit()
                apagar(ctx, false)
                Bundle().apply { putBoolean("ok", true) }
            }
            else -> throw IllegalArgumentException("No sé hacer «$method»")
        }
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        comprobarQuienPide()
        if (uri.lastPathSegment != "todo.zip" || mode != "r") throw FileNotFoundException(uri.toString())
        val (leer, escribir) = ParcelFileDescriptor.createReliablePipe()
        Thread({
            try {
                ParcelFileDescriptor.AutoCloseOutputStream(escribir).use { salida -> PaqueteMudanza.escribir(raiz(), salida) }
            } catch (e: Exception) {
                Log.e(TAG, "El paquete se cortó", e)
                try {
                    escribir.closeWithError(e.message ?: "error")
                } catch (_: Exception) {
                }
            }
        }, "mudanza-paquete").start()
        return leer
    }

    override fun getType(uri: Uri): String = "application/zip"
    override fun query(uri: Uri, p: Array<out String>?, s: String?, a: Array<out String>?, o: String?): Cursor? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, s: String?, a: Array<out String>?): Int = 0
    override fun update(uri: Uri, values: ContentValues?, s: String?, a: Array<out String>?): Int = 0
}
