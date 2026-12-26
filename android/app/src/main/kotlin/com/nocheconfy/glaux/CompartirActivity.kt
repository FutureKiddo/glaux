package com.nocheconfy.glaux

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.os.Bundle

/**
 * Lo que sale en "Compartir" y "Abrir con" de otras apps: un mensaje de
 * WhatsApp (texto) o archivos (PDF del profesorado, fotos, documentos...).
 *
 * Es invisible: se lo pasa a MainActivity en su propia tarea (si la app ya
 * estaba abierta, le llega ahí mismo) y se cierra. Los archivos los copia
 * MainActivity (aquí no da tiempo: esta pantalla tiene que cerrarse ya).
 */
class CompartirActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val archivos = archivosDe(intent)
        val texto = intent?.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
        when {
            archivos.isNotEmpty() -> startActivity(
                Intent(this, MainActivity::class.java).apply {
                    action = MainActivity.ACCION_ARCHIVOS
                    // Con ClipData + el permiso, MainActivity también puede leerlos.
                    clipData = ClipData.newRawUri("archivos", archivos.first()).apply {
                        archivos.drop(1).forEach { addItem(ClipData.Item(it)) }
                    }
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                },
            )
            !texto.isNullOrBlank() -> startActivity(
                Intent(this, MainActivity::class.java).apply {
                    action = MainActivity.ACCION_COMPARTIR
                    putExtra(Intent.EXTRA_TEXT, texto)
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                },
            )
        }
        finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }

    @Suppress("DEPRECATION")
    private fun archivosDe(intent: Intent?): List<Uri> {
        if (intent == null) return emptyList()
        return when (intent.action) {
            Intent.ACTION_VIEW -> listOfNotNull(intent.data)
            Intent.ACTION_SEND -> listOfNotNull(intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))
            Intent.ACTION_SEND_MULTIPLE -> intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty()
            else -> emptyList()
        }
    }
}
