package com.nocheconfy.glaux.widgets

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import com.nocheconfy.glaux.MainActivity
import com.nocheconfy.glaux.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.time.LocalTime

/**
 * Notificación fija (opcional) con la clase de ahora y la siguiente. Se
 * actualiza en cada cambio de clase con el mismo reloj que los widgets, y
 * solo sale en tu horario de clase (desde un poco antes de la primera).
 */
object NotificacionClase {
    private const val CANAL = "clase_actual"
    private const val ID = 4242

    fun activada(context: Context): Boolean =
        claveWidget(context, "glaux.notifClase") == "true"

    fun actualizar(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java) ?: return
        val tramo = if (activada(context)) DatosWidgets.tramoActual(context) else null
        val dia = DatosWidgets.horarioParaMostrar(context)
        val m = LocalTime.now().let { it.hour * 60 + it.minute }
        val enHorario = dia != null && dia.esHoy && dia.clases.isNotEmpty() &&
            m >= dia.clases.first().inicio - 45 && m < dia.clases.last().fin
        if (tramo == null || !enHorario || tramo.noche) {
            nm.cancel(ID)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(CANAL) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CANAL, "Clase de ahora", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "La clase de ahora y la siguiente, mientras estás en el instituto"
                    setShowBadge(false)
                },
            )
        }
        val abrir = PendingIntent.getActivity(
            context,
            7,
            Intent(context, MainActivity::class.java).apply {
                action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
                data = Uri.parse("glaux://horario")
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val texto = listOfNotNull(tramo.detalle, tramo.siguiente).joinToString(" · ")
        val notificacion = NotificationCompat.Builder(context, CANAL)
            .setSmallIcon(R.drawable.ic_notificacion)
            .setContentTitle("${tramo.etiqueta}: ${tramo.titulo}")
            .setContentText(texto)
            .setStyle(NotificationCompat.BigTextStyle().bigText(texto))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(false)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setContentIntent(abrir)
            .apply { tramo.color?.let { color = it } }
            .build()
        runCatching { nm.notify(ID, notificacion) }
    }
}
