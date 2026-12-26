package com.nocheconfy.glaux

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat

/**
 * Atajos al mantener pulsado el icono de Lucero: Pomodoro, Pegar recordatorios
 * y Nuevo examen. Pasan por LanzadorActivity para no reiniciar la app si ya
 * estaba abierta. Como el icono cambia (sol/luna), se vuelven a publicar en el
 * icono que esté activo cada vez.
 */
object Atajos {
    private data class Atajo(val id: String, val ruta: String, val corto: String, val largo: String, val icono: Int)

    private val atajos = listOf(
        Atajo("pomodoro", "pomodoro", "Pomodoro", "Empezar a concentrarme", R.drawable.ic_atajo_pomodoro),
        Atajo("pegar", "pegar", "Pegar", "Pegar recordatorios", R.drawable.ic_atajo_pegar),
        Atajo("examen", "nuevoExamen", "Examen", "Nuevo examen", R.drawable.ic_atajo_examen),
    )

    fun publicar(context: Context, actividad: ComponentName? = IconoApp.aliasActivo(context)) {
        runCatching {
            val lista = atajos.map { a ->
                ShortcutInfoCompat.Builder(context, a.id)
                    .setShortLabel(a.corto)
                    .setLongLabel(a.largo)
                    .setIcon(IconCompat.createWithResource(context, a.icono))
                    .setIntent(
                        Intent(context, LanzadorActivity::class.java)
                            .setAction(Intent.ACTION_VIEW)
                            .putExtra(LanzadorActivity.EXTRA_RUTA, a.ruta),
                    )
                    .apply { if (actividad != null) setActivity(actividad) }
                    .build()
            }
            ShortcutManagerCompat.setDynamicShortcuts(context, lista)
        }
    }
}
