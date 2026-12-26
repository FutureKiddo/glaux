package com.nocheconfy.glaux.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.nocheconfy.glaux.R
import java.time.format.TextStyle as EstiloFecha
import java.util.Locale

/**
 * Widget «Hoy» (4×2): la agenda del día como una lista con rayas finas — hora, clase y aula, y
 * debajo lo que hay que tener hecho para hoy. Cuando ya no queda nada, el siguiente día con algo.
 * (Antes era el widget de clases; se queda con su receptor para que los que ya estaban puestos sigan.)
 */
class WidgetHorario : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val agenda = DatosWidgets.agenda(context)
        provideContent { ContenidoHoy(context, colores, agenda) }
    }
}

private const val ALTO_FILA = 38

@Composable
private fun ContenidoHoy(context: Context, c: ColoresWidget, a: AgendaWidget?) {
    val tam = LocalSize.current
    val ancho = tam.width >= 240.dp
    // Cuántas filas caben debajo de la cabecera (relleno 16 + cabecera ~30 + hueco 6).
    val caben = (((tam.height.value - 32f - 36f) / (ALTO_FILA + 1)).toInt()).coerceAtLeast(1)
    val raya = if (c.cristal) 0x24FFFFFF else c.superficie2
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.superficie)
            .padding(horizontal = 20.dp, vertical = 16.dp)
            .clickable(abrirApp(context, "horario")),
    ) {
        Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            if (c.cristal) {
                androidx.glance.Image(
                    androidx.glance.ImageProvider(R.drawable.w_cal),
                    contentDescription = null,
                    modifier = GlanceModifier.width(24.dp).height(24.dp),
                )
            } else {
                IconoWidget(R.drawable.ic_w_today, c.acentoTexto, tam = 20)
            }
            Spacer(GlanceModifier.width(8.dp))
            Text(a?.etiqueta ?: "Hoy", style = estilo(c.texto, 18, negrita = true), maxLines = 1, modifier = GlanceModifier.defaultWeight())
            a?.let {
                val dia = it.fecha.dayOfWeek.getDisplayName(EstiloFecha.FULL, Locale("es", "ES"))
                Text("$dia ${it.fecha.dayOfMonth}", style = estilo(c.textoSecundario, 13), maxLines = 1)
            }
        }
        Spacer(GlanceModifier.height(6.dp))
        when {
            a == null -> Text("Abre Glaux para ver aquí tu día.", style = estilo(c.textoSecundario, 13))
            a.filas.isEmpty() -> Text("Nada a la vista esta semana.", style = estilo(c.textoSecundario, 13))
            else -> a.filas.take(caben).forEachIndexed { i, f ->
                Box(modifier = GlanceModifier.fillMaxWidth().height(1.dp).background(Color(raya))) {}
                Row(
                    modifier = GlanceModifier.fillMaxWidth().height(ALTO_FILA.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(
                        f.hora ?: "·",
                        style = TextStyle(
                            color = ColorProvider(Color(if (f.ahora) c.texto else c.textoSecundario)),
                            fontSize = 14.sp,
                        ),
                        maxLines = 1,
                        modifier = GlanceModifier.width(60.dp),
                    )
                    Text(
                        f.titulo,
                        style = TextStyle(
                            color = ColorProvider(Color(c.texto)),
                            fontSize = 16.sp,
                            fontWeight = if (i == 0) FontWeight.Bold else FontWeight.Medium,
                        ),
                        maxLines = 1,
                        modifier = GlanceModifier.defaultWeight(),
                    )
                    if (ancho && f.detalle != null) {
                        Spacer(GlanceModifier.width(8.dp))
                        Text(f.detalle, style = estilo(c.textoSecundario, 12), maxLines = 1)
                    }
                }
            }
        }
    }
}

class ReceptorWidgetHorario : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetHorario()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}
