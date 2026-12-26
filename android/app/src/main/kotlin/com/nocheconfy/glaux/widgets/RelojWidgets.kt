package com.nocheconfy.glaux.widgets

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.glance.action.Action
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.updateAll
import com.nocheconfy.glaux.MainActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Mantiene los widgets al día aunque la app esté cerrada: programa una alarma
 * para el próximo cambio (siguiente clase, fin del Pomodoro, amanecer,
 * anochecer o medianoche) y, cuando suena, los vuelve a dibujar.
 */
object RelojWidgets {
    private const val ACCION = "com.nocheconfy.glaux.ACTUALIZAR_WIDGETS"

    private val receptores = listOf(
        ReceptorWidgetDia::class.java,
        ReceptorWidgetHorario::class.java,
        ReceptorWidgetHabitos::class.java,
        ReceptorWidgetManana::class.java,
        ReceptorWidgetCuenta::class.java,
        ReceptorWidgetExamen::class.java,
        ReceptorWidgetPomodoro::class.java,
        ReceptorWidgetUnHabito::class.java,
        ReceptorWidgetTareas::class.java,
        ReceptorWidgetTiempo::class.java,
        ReceptorWidgetAlarma::class.java,
    )

    /** ¿Hay algún widget de Lucero en la pantalla de inicio? */
    fun hayWidgets(context: Context): Boolean {
        val gestor = AppWidgetManager.getInstance(context)
        return receptores.any { gestor.getAppWidgetIds(ComponentName(context, it)).isNotEmpty() }
    }

    fun programar(context: Context) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val pendiente = PendingIntent.getBroadcast(
            context,
            1,
            Intent(context, RelojWidgetsReceiver::class.java).setAction(ACCION),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        am.cancel(pendiente)
        // Hace falta el reloj si hay widgets o si está la notificación de la clase de ahora.
        if (!hayWidgets(context) && !NotificacionClase.activada(context)) return
        // La barra del widget de clases avanza mientras estás en clase (solo si está puesto).
        val gestor = AppWidgetManager.getInstance(context)
        val hayClases = gestor.getAppWidgetIds(ComponentName(context, ReceptorWidgetHorario::class.java)).isNotEmpty()
        val cuando = DatosWidgets.proximaFrontera(context, cadaPocosMinutos = hayClases && DatosWidgets.enClaseORecreo(context))
        val exacta = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exacta) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        }
    }

    suspend fun actualizarTodo(context: Context) {
        WidgetDia().updateAll(context)
        WidgetHorario().updateAll(context)
        WidgetHabitos().updateAll(context)
        WidgetManana().updateAll(context)
        WidgetCuenta().updateAll(context)
        WidgetExamen().updateAll(context)
        WidgetPomodoro().updateAll(context)
        WidgetUnHabito().updateAll(context)
        WidgetTareas().updateAll(context)
        WidgetTiempo().updateAll(context)
        WidgetAlarma().updateAll(context)
    }
}

class RelojWidgetsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pendiente = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                RelojWidgets.actualizarTodo(context)
                NotificacionClase.actualizar(context)
            } finally {
                RelojWidgets.programar(context)
                pendiente.finish()
            }
        }
    }
}

/** Al tocar un widget: abre la app en [ruta] (hoy, horario, examenes o pomodoro). */
fun abrirApp(context: Context, ruta: String): Action = actionStartActivity(
    Intent(context, MainActivity::class.java).apply {
        action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
        data = Uri.parse("glaux://$ruta")
    },
)
