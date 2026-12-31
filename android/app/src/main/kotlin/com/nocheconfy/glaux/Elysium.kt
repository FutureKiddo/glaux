package com.nocheconfy.glaux

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.IntentCompat
import androidx.glance.appwidget.updateAll
import com.nocheconfy.glaux.widgets.DatosTareas
import com.nocheconfy.glaux.widgets.WidgetTareas
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import org.json.JSONObject

/**
 * Los widgets de la familia los dibuja Elysium Móvil (com.nocheconfy.elysium): Glaux solo le pasa
 * sus datos. Contrato v1 en elysium-movil/docs/widgets-contrato.md (el usuario, 26-12-2026).
 *
 * - [enviar] es lo del contrato, tal cual. [enviarTodo] manda todas las claves glaux.* de
 *   HomeWidgetPreferences, las mismas que leen los widgets de Glaux (widgets/DatosWidgets.kt).
 * - [ReceptorElysium] responde a «PEDIR» y hace las órdenes de las tareas.
 * - [rutaDe] traduce la pantalla que pide Elysium al tocar un widget a una ruta de Glaux.
 */
object Elysium {
    private const val PAQUETE = "com.nocheconfy.elysium"
    const val PEDIR = "com.nocheconfy.elysium.PEDIR"
    const val ORDEN = "com.nocheconfy.elysium.ORDEN"
    private const val PREFS = "HomeWidgetPreferences"
    private const val LIMITE = 100 * 1024

    /** Elysium mira quién le manda algo por el creador de este PendingIntent (no se puede falsear). */
    fun quien(ctx: Context): PendingIntent = PendingIntent.getBroadcast(
        ctx, 0, Intent("com.nocheconfy.elysium.QUIEN").setPackage(ctx.packageName),
        PendingIntent.FLAG_IMMUTABLE,
    )

    /** Le manda a Elysium lo último para sus widgets. Si Elysium no está, no pasa nada. */
    fun enviar(ctx: Context, datos: JSONObject, imagen: ByteArray? = null) {
        val i = Intent("com.nocheconfy.elysium.DATOS")
            .setPackage(PAQUETE)
            .addFlags(Intent.FLAG_INCLUDE_STOPPED_PACKAGES)
            .putExtra("version", 1)
            .putExtra("quien", quien(ctx))
            .putExtra("datos", datos.toString())   // como mucho 100 KB
        if (imagen != null) i.putExtra("imagen", imagen) // solo Apolus: JPEG, 320 px, como mucho 150 KB
        ctx.sendBroadcast(i)
    }

    /**
     * Todas las claves glaux.* tal cual (el valor es la misma cadena que guarda la app).
     * Lo de antes de mudarse (lucero.*) va con el nombre nuevo si aún no hay uno glaux.*:
     * así Elysium tiene datos aunque Glaux no se haya abierto después de la mudanza.
     */
    fun datos(ctx: Context): JSONObject {
        val todo = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).all
        val datos = JSONObject()
        for ((clave, valor) in todo) {
            if (clave.startsWith("glaux.") && valor is String) datos.put(clave, valor)
        }
        for ((clave, valor) in todo) {
            if (!clave.startsWith("lucero.") || valor !is String) continue
            val nueva = "glaux." + clave.removePrefix("lucero.")
            if (!datos.has(nueva)) datos.put(nueva, valor)
        }
        return datos
    }

    fun enviarTodo(ctx: Context) {
        runCatching {
            val datos = datos(ctx)
            // Elysium tira lo que pase de 100 KB: mejor no mandarlo (no pasa con datos normales).
            if (datos.toString().toByteArray().size > LIMITE) return
            enviar(ctx, datos)
        }
    }

    /** ¿Lo manda Elysium? Por el creador del PendingIntent «quien», que no se puede falsear. */
    fun deElysium(intent: Intent): Boolean {
        val quien = runCatching {
            IntentCompat.getParcelableExtra(intent, "quien", PendingIntent::class.java)
        }.getOrNull()
        return quien?.creatorPackage == PAQUETE
    }

    /**
     * La pantalla que pide Elysium al abrir Glaux (extra «elysium.pantalla»), como ruta de
     * navegacion.dart, o null si no la hay o no se conoce (entonces se abre normal).
     * Los botones del Pomodoro abren Glaux en el Pomodoro con «elysium.orden»
     * (pomodoro_empezar, pomodoro_pausar o pomodoro_parar), y la app lo hace al abrirse.
     */
    fun rutaDe(intent: Intent?): String? =
        ruta(intent?.getStringExtra("elysium.pantalla"), intent?.getStringExtra("elysium.orden"))

    /** [rutaDe] sin Android de por medio (android/app/src/test/.../ElysiumTest.kt). */
    fun ruta(pantalla: String?, orden: String?): String? {
        return when (pantalla) {
            "hoy" -> "hoy"
            "horario" -> "horario"
            "tareas" -> "tareas"
            "tarea_nueva" -> "nuevaTarea"
            "examenes" -> "examenes"
            "pomodoro" -> when (orden) {
                "pomodoro_empezar" -> "pomodoro?accion=empezar"
                "pomodoro_pausar" -> "pomodoro?accion=pausar"
                "pomodoro_parar" -> "pomodoro?accion=parar"
                else -> "pomodoro"
            }
            else -> null
        }
    }
}

/**
 * Lo que pide Elysium: «PEDIR» (volver a mandar los datos) y «ORDEN».
 * Órdenes: tarea_hecha y tarea_deshacer, con «id». Se apuntan como en el widget de Tareas:
 * quedan marcadas y la app las da por hechas al abrirse. Las desconocidas se ignoran.
 */
class ReceptorElysium : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (!Elysium.deElysium(intent)) return // solo Elysium
        when (intent.action) {
            Elysium.PEDIR -> Elysium.enviarTodo(ctx)
            Elysium.ORDEN -> {
                val id = intent.getStringExtra("id")?.takeIf { it.isNotBlank() } ?: return
                val hecha = when (intent.getStringExtra("orden")) {
                    "tarea_hecha" -> true
                    "tarea_deshacer" -> false
                    else -> return
                }
                DatosTareas.marcar(ctx, id, hecha)
                Elysium.enviarTodo(ctx)
                // Y el widget de Tareas de Glaux, mientras siga puesto.
                val pendiente = goAsync()
                CoroutineScope(Dispatchers.Default).launch {
                    try {
                        WidgetTareas().updateAll(ctx)
                    } finally {
                        pendiente.finish()
                    }
                }
            }
        }
    }
}
