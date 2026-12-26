package com.nocheconfy.glaux.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.text.Text
import com.nocheconfy.glaux.R

/** Widget pequeño (2×2): cuenta atrás del próximo examen, con el número grande en el color de acento. */
class WidgetExamen : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val examen = DatosWidgets.proximoExamen(context)
        provideContent { ContenidoExamen(context, colores, examen) }
    }
}

@Composable
private fun ContenidoExamen(context: Context, c: ColoresWidget, e: ExamenWidget?) {
    // La tarjeta de exámenes de la app (la de "Próximo examen" en Hoy).
    val texto = c.examenesTexto
    val entrega = e?.tipo == "Entrega"
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.examenesFondo)
            .padding(16.dp)
            .clickable(abrirApp(context, "examenes")),
    ) {
        EtiquetaWidget(
            if (entrega) R.drawable.ic_w_assignment_turned_in else R.drawable.ic_w_quiz,
            if (entrega) "Próxima entrega" else "Próximo examen",
            texto,
        )
        Spacer(GlanceModifier.defaultWeight())
        if (e == null) {
            Text("Nada a la vista", style = estilo(texto, 18, negrita = true), maxLines = 2)
        } else {
            when (e.dias) {
                0L -> Text("Hoy", style = estilo(texto, 36, negrita = true), maxLines = 1)
                1L -> Text("Mañana", style = estilo(texto, 28, negrita = true), maxLines = 1)
                else -> Row(verticalAlignment = Alignment.Bottom) {
                    Text("${e.dias}", style = estilo(texto, 44, negrita = true), maxLines = 1)
                    Text(" días", style = estilo(texto, 15, negrita = true), maxLines = 1)
                }
            }
            Hueco(4)
            Text(e.asignatura ?: e.titulo, style = estilo(texto, 15, negrita = true), maxLines = 1)
            if (e.asignatura != null) Text(e.titulo, style = estilo(texto, 12), maxLines = 1)
        }
    }
}

class ReceptorWidgetExamen : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetExamen()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}
