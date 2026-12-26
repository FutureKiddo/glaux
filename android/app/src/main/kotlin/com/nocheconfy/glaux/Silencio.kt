package com.nocheconfy.glaux

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import com.nocheconfy.glaux.widgets.NotificacionClase
import com.nocheconfy.glaux.widgets.RelojWidgets
import org.json.JSONObject

/**
 * Silencio automático:
 *  - En clase: pone el móvil en vibración mientras dura tu horario (de la
 *    primera clase a la última) y lo deja como estaba al terminar.
 *  - En el Pomodoro: activa "No molestar" mientras te concentras (si le has
 *    dado permiso a Lucero; si no, vibración).
 * Los tramos los calcula la app (lib/core/silencio.dart) y los guarda en
 * "HomeWidgetPreferences" → "glaux.silencio".
 */
object Silencio {
    private const val PREFS = "lucero_silencio"
    private const val ACCION_CLASE = "com.nocheconfy.glaux.SILENCIO_CLASE"
    private const val ACCION_FIN_POMODORO = "com.nocheconfy.glaux.FIN_NO_MOLESTAR"

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun audio(context: Context) = context.getSystemService(AudioManager::class.java)

    private fun notificaciones(context: Context) = context.getSystemService(NotificationManager::class.java)

    fun tienePermisoNoMolestar(context: Context): Boolean =
        notificaciones(context)?.isNotificationPolicyAccessGranted == true

    fun pedirPermisoNoMolestar(context: Context) {
        context.startActivity(
            Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
    }

    // =================== En clase ===================

    /** Tramos [desde, hasta] (milisegundos) en que hay que silenciar, si está activado. */
    private fun tramos(context: Context): List<Pair<Long, Long>> {
        val texto = com.nocheconfy.glaux.widgets.claveWidget(context, "glaux.silencio") ?: return emptyList()
        return runCatching {
            val j = JSONObject(texto)
            if (!j.optBoolean("activo")) return emptyList()
            val lista = j.getJSONArray("tramos")
            (0 until lista.length()).map { lista.getJSONArray(it).let { t -> t.getLong(0) to t.getLong(1) } }
        }.getOrDefault(emptyList())
    }

    /** Pone o quita la vibración según la hora y programa el siguiente cambio. */
    fun actualizarClase(context: Context) {
        val ahora = System.currentTimeMillis()
        val lista = tramos(context)
        val dentro = lista.any { (d, h) -> ahora in d until h }
        val p = prefs(context)
        val am = audio(context) ?: return
        if (dentro && !p.getBoolean("claseActiva", false)) {
            p.edit().putBoolean("claseActiva", true).putInt("modoAntesClase", am.ringerMode).apply()
            if (am.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                runCatching { am.ringerMode = AudioManager.RINGER_MODE_VIBRATE }
            }
        } else if (!dentro && p.getBoolean("claseActiva", false)) {
            p.edit().putBoolean("claseActiva", false).apply()
            // Solo se devuelve si sigue en vibración (si lo cambiaste tú, se respeta).
            if (am.ringerMode == AudioManager.RINGER_MODE_VIBRATE) {
                runCatching { am.ringerMode = p.getInt("modoAntesClase", AudioManager.RINGER_MODE_NORMAL) }
            }
        }
        // Siguiente cambio (empieza o acaba un tramo).
        val siguiente = lista.flatMap { listOf(it.first, it.second) }.filter { it > ahora }.minOrNull()
        programar(context, ACCION_CLASE, 2, siguiente?.plus(1000))
    }

    // =================== Pomodoro ===================

    fun activarNoMolestar(context: Context, hasta: Long) {
        val p = prefs(context)
        if (!p.getBoolean("pomodoroActivo", false)) {
            val nm = notificaciones(context)
            if (tienePermisoNoMolestar(context) && nm != null) {
                p.edit().putBoolean("pomodoroActivo", true).putBoolean("pomodoroFiltro", true)
                    .putInt("filtroAntes", nm.currentInterruptionFilter).apply()
                runCatching { nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY) }
            } else {
                val am = audio(context) ?: return
                p.edit().putBoolean("pomodoroActivo", true).putBoolean("pomodoroFiltro", false)
                    .putInt("modoAntesPomodoro", am.ringerMode).apply()
                if (am.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
                    runCatching { am.ringerMode = AudioManager.RINGER_MODE_VIBRATE }
                }
            }
        }
        // Por si la app se cierra: se quita sola al acabar el bloque.
        programar(context, ACCION_FIN_POMODORO, 3, hasta + 1000)
    }

    fun desactivarNoMolestar(context: Context) {
        val p = prefs(context)
        programar(context, ACCION_FIN_POMODORO, 3, null)
        if (!p.getBoolean("pomodoroActivo", false)) return
        p.edit().putBoolean("pomodoroActivo", false).apply()
        if (p.getBoolean("pomodoroFiltro", false)) {
            val nm = notificaciones(context) ?: return
            if (nm.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_PRIORITY) {
                runCatching { nm.setInterruptionFilter(p.getInt("filtroAntes", NotificationManager.INTERRUPTION_FILTER_ALL)) }
            }
        } else {
            val am = audio(context) ?: return
            if (am.ringerMode == AudioManager.RINGER_MODE_VIBRATE && !p.getBoolean("claseActiva", false)) {
                runCatching { am.ringerMode = p.getInt("modoAntesPomodoro", AudioManager.RINGER_MODE_NORMAL) }
            }
        }
    }

    // =================== Alarmas ===================

    private fun programar(context: Context, accion: String, codigo: Int, cuando: Long?) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val pendiente = PendingIntent.getBroadcast(
            context,
            codigo,
            Intent(context, SilencioReceiver::class.java).setAction(accion),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        am.cancel(pendiente)
        if (cuando == null) return
        val exacta = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exacta) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        }
    }

    internal fun alRecibir(context: Context, accion: String?) {
        when (accion) {
            ACCION_FIN_POMODORO -> desactivarNoMolestar(context)
            else -> actualizarClase(context)
        }
    }
}

class SilencioReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Silencio.alRecibir(context, intent.action)
    }
}

/** Al encender el móvil (o actualizar la app) se vuelven a programar las alarmas. */
class ArranqueReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Silencio.actualizarClase(context)
        RelojWidgets.programar(context)
        NotificacionClase.actualizar(context)
        IconoApp.programar(context)
        AlarmaPomodoro.reprogramar(context)
    }
}
