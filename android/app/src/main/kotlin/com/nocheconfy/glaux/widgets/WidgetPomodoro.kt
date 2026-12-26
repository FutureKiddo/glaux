package com.nocheconfy.glaux.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.text.Text
import androidx.glance.layout.size
import androidx.glance.unit.ColorProvider
import com.nocheconfy.glaux.R
import java.time.Instant
import java.time.ZoneId

/** Widget Pomodoro (2×2, redondo): al tocarlo abre la app directamente en el temporizador. */
class WidgetPomodoro : GlanceAppWidget() {
    // Exact: así se conoce el tamaño real y el círculo sale redondo.
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val pomodoro = DatosWidgets.pomodoro(context)
        provideContent { ContenidoPomodoro(context, colores, pomodoro) }
    }
}

@Composable
private fun ContenidoPomodoro(context: Context, c: ColoresWidget, p: PomodoroWidget?) {
    val tam = LocalSize.current
    val diametro = minOf(tam.width, tam.height) - 6.dp
    val fin = p?.fin?.let {
        val t = Instant.ofEpochMilli(it).atZone(ZoneId.systemDefault()).toLocalTime()
        "%d:%02d".format(t.hour, t.minute)
    }

    Box(modifier = GlanceModifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        // Anillo del color de acento con el círculo dentro.
        Box(
            modifier = GlanceModifier
                .size(diametro)
                .background(Color(c.acento))
                .cornerRadius(diametro / 2)
                .padding(7.dp)
                .clickable(abrirApp(context, "pomodoro")),
            contentAlignment = Alignment.Center,
        ) {
            Box(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .background(Color(c.superficie))
                    .cornerRadius((diametro - 14.dp) / 2),
                contentAlignment = Alignment.Center,
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Image(
                        provider = ImageProvider(
                            if (p?.enMarcha == true) R.drawable.ic_widget_pausa else R.drawable.ic_widget_play,
                        ),
                        contentDescription = if (p?.enMarcha == true) "Pomodoro en marcha" else "Empezar Pomodoro",
                        colorFilter = ColorFilter.tint(ColorProvider(Color(c.acentoTexto))),
                        modifier = GlanceModifier.size(26.dp),
                    )
                    Spacer(GlanceModifier.height(2.dp))
                    Text(
                        if (p?.enMarcha == true) p.fase else (p?.fase ?: "Concentración"),
                        style = estilo(c.textoSecundario, 11, negrita = true),
                        maxLines = 1,
                    )
                    Text(
                        when {
                            p?.enMarcha == true && fin != null -> "hasta $fin"
                            p?.enPausa == true -> "En pausa"
                            else -> "${p?.minutos ?: 25} min"
                        },
                        style = estilo(c.texto, 17, negrita = true),
                        maxLines = 1,
                    )
                    p?.asignatura?.let { Text(it, style = estilo(c.textoSecundario, 11), maxLines = 1) }
                }
            }
        }
    }
}

class ReceptorWidgetPomodoro : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetPomodoro()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}
