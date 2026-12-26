package com.nocheconfy.glaux

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent

/**
 * Icono de Glaux: siempre el búho (estilo Mármol, solo tema oscuro).
 *
 * En Lucero el icono cambiaba (luna/sol en cada color, con un activity-alias por
 * icono). Ahora hay un único alias, «Lanzador_glaux», activo desde el manifiesto,
 * así que aquí ya no se cambia nada: solo se vuelven a publicar los atajos en él
 * y se quita la alarma del amanecer/anochecer que dejó la versión anterior.
 */
object IconoApp {
    private const val ACCION_ALARMA = "com.nocheconfy.glaux.CAMBIAR_ICONO"
    private const val ALIAS = "Lanzador_glaux"

    /** El icono ya no cambia: para la app es como en la versión de pruebas. */
    fun disponible(context: Context): Boolean = false

    /** Glaux solo tiene tema oscuro (Mármol): los widgets también. */
    fun temaOscuro(context: Context): Boolean = true

    /** Minutos del día en que se refrescan los widgets (antes: amanecer y anochecer). */
    fun horasCambioTema(context: Context): Pair<Int, Int> = (7 * 60) to (20 * 60)

    /** La entrada del cajón de apps (null en la versión de pruebas, donde es MainActivity). */
    fun aliasActivo(context: Context): ComponentName? =
        if (!context.resources.getBoolean(R.bool.icono_dinamico)) null
        else ComponentName(context.packageName, "${MainActivity::class.java.`package`!!.name}.$ALIAS")

    /** Al abrir o actualizar la app: los atajos (mantener pulsado el icono) en el búho. */
    fun actualizar(context: Context) {
        Atajos.publicar(context, aliasActivo(context))
    }

    /** Quita la alarma del cambio de icono que programaba Lucero (ya no hace falta). */
    fun programar(context: Context) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val intent = Intent(context, CambioIconoReceiver::class.java).setAction(ACCION_ALARMA)
        val pendiente = PendingIntent.getBroadcast(
            context, 0, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        am.cancel(pendiente)
    }
}
