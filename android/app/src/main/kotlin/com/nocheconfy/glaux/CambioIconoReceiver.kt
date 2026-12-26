package com.nocheconfy.glaux

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Se despierta con la alarma del amanecer/anochecer, al reiniciar el móvil,
 * al actualizar la app o si cambia la hora del móvil: pone el icono que toca
 * y programa el siguiente cambio.
 */
class CambioIconoReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        IconoApp.actualizar(context)
        IconoApp.programar(context)
    }
}
