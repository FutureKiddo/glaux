package com.nocheconfy.glaux.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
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
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.nocheconfy.glaux.R

/** Texto con un color de la paleta (los colores llegan como Int ARGB). */
internal fun estilo(color: Int, tam: Int, negrita: Boolean = false) = TextStyle(
    color = ColorProvider(Color(color)),
    fontSize = tam.sp,
    fontWeight = if (negrita) FontWeight.Bold else FontWeight.Normal,
)

/** Widget grande (4×2): lo de ahora (o el plan de esta noche), lo siguiente, el Pomodoro y los hábitos de hoy. */
class WidgetDia : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val tramo = DatosWidgets.tramoActual(context)
        val habitos = DatosWidgets.habitosHoy(context)
        provideContent { ContenidoDia(context, colores, tramo, habitos) }
    }
}

@Composable
private fun ContenidoDia(context: Context, c: ColoresWidget, tramo: Tramo?, habitos: List<HabitoWidget>) {
    // En clase: la tarjeta de color de las clases, como la de "Ahora" en Hoy. Si no, la normal.
    val enClase = tramo != null && !tramo.noche && tramo.color != null
    val fondo = if (enClase) c.clasesFondo else c.superficie
    val texto = if (enClase) c.clasesTexto else c.texto
    val secundario = if (enClase) c.clasesTexto else c.textoSecundario
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, fondo)
            .padding(horizontal = 18.dp, vertical = 14.dp)
            .clickable(abrirApp(context, "hoy")),
    ) {
        Row(modifier = GlanceModifier.fillMaxWidth().defaultWeight(), verticalAlignment = Alignment.CenterVertically) {
            Column(modifier = GlanceModifier.defaultWeight()) {
                // La píldora de la tarjeta ("Ahora", "Para esta noche"...).
                when {
                    enClase -> PildoraWidget(tramo!!.etiqueta, c.clasesTexto, c.clasesFondo)
                    tramo?.noche == true -> EtiquetaWidget(R.drawable.ic_w_bedtime, tramo.etiqueta, c.acentoTexto)
                    else -> EtiquetaWidget(R.drawable.ic_w_today, tramo?.etiqueta ?: "Glaux", c.acentoTexto)
                }
                Hueco(6)
                Text(
                    tramo?.titulo ?: "Abre Glaux",
                    style = estilo(texto, 22, negrita = true),
                    maxLines = 1,
                )
                val detalle = tramo?.detalle ?: if (tramo == null) "Para ver tu día aquí" else null
                detalle?.let { Text(it, style = estilo(secundario, 13), maxLines = 1) }
                tramo?.siguiente?.let {
                    Hueco(2)
                    Text(it, style = estilo(secundario, 13), maxLines = 1)
                }
            }
            Spacer(GlanceModifier.width(10.dp))
            // Botón para empezar el Pomodoro.
            Box(
                modifier = GlanceModifier
                    .size(56.dp)
                    .background(Color(c.acento))
                    .cornerRadius(28.dp)
                    .clickable(abrirApp(context, "pomodoro")),
                contentAlignment = Alignment.Center,
            ) {
                IconoWidget(R.drawable.ic_widget_play, c.sobreAcento, tam = 28, descripcion = "Empezar Pomodoro")
            }
        }
        if (habitos.isNotEmpty()) {
            Hueco(8)
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconoWidget(R.drawable.ic_w_local_fire_department, secundario, tam = 14)
                Spacer(GlanceModifier.width(6.dp))
                // Un punto por hábito: relleno si está hecho.
                habitos.take(10).forEach { h ->
                    PuntoWidget(if (h.hecho) (if (enClase) c.clasesTexto else c.acentoTexto) else (if (enClase) c.superficie else c.superficie2))
                    Spacer(GlanceModifier.width(5.dp))
                }
                Spacer(GlanceModifier.width(3.dp))
                Text(
                    "${habitos.count { it.hecho }} de ${habitos.size} hábitos",
                    style = estilo(secundario, 12),
                    maxLines = 1,
                )
            }
        }
    }
}

class ReceptorWidgetDia : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetDia()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}
