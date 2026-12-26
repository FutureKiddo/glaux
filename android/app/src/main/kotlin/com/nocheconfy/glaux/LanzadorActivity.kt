package com.nocheconfy.glaux

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * Lanzador intermedio (invisible): es lo que abren los iconos del cajón de apps
 * y los atajos (mantener pulsado el icono).
 *
 * Abre MainActivity en su propia tarea y se cierra al instante. Así la app
 * nunca "cuelga" de la entrada del icono, y cuando IconoApp cambia de icono
 * (desactivando una entrada y activando otra) Android ya no cierra la app.
 *
 * Los avisos también llegan por aquí (flutter_local_notifications abre "la app",
 * que es esta entrada): se pasan a MainActivity con su acción y sus datos tal
 * cual, o la app no sabría a qué pantalla llevar.
 *
 * Elysium (que dibuja los widgets de la familia) abre Glaux por aquí con su intent de
 * arranque y el extra «elysium.pantalla»: se convierte en la misma ruta que usan los atajos.
 */
class LanzadorActivity : Activity() {
    companion object {
        /** Pantalla a la que lleva un atajo (pomodoro, pegar, nuevoExamen). */
        const val EXTRA_RUTA = "glaux.ruta"

        /** El de antes: los atajos fijados en la pantalla de inicio antes de la 2.3.0 lo siguen llevando. */
        private const val EXTRA_RUTA_VIEJO = "lucero.ruta"

        /** Acciones con las que flutter_local_notifications abre la app al tocar un aviso. */
        val ACCIONES_AVISO = setOf("SELECT_NOTIFICATION", "SELECT_FOREGROUND_NOTIFICATION")
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Al tocar un widget de Elysium llega «elysium.pantalla» (Elysium.kt).
        val ruta = intent?.getStringExtra(EXTRA_RUTA) ?: intent?.getStringExtra(EXTRA_RUTA_VIEJO)
            ?: Elysium.rutaDe(intent)
        val accion = intent?.action
        if (accion in ACCIONES_AVISO && MainActivity.esAlarma(intent)) {
            // La alarma del Pomodoro con el móvil bloqueado: tiene que poder abrir la app por encima.
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O_MR1) setShowWhenLocked(true)
        }
        val abrir = Intent(this, MainActivity::class.java).apply {
            if (accion in ACCIONES_AVISO) {
                action = accion
                intent?.extras?.let { putExtras(it) }
                // A la MainActivity que ya hay (le llega en onNewIntent), aunque tenga algo encima.
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            } else if (ruta != null) {
                // Igual que los widgets: la app lo recibe como un enlace glaux://ruta.
                action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
                data = Uri.parse("glaux://$ruta")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            } else {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                // Si la app ya estaba abierta en segundo plano, vuelve a ella tal cual.
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
                intent?.extras?.let { putExtras(it) }
            }
        }
        startActivity(abrir)
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }
}
