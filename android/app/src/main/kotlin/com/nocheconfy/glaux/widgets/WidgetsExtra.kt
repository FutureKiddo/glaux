package com.nocheconfy.glaux.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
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
import androidx.glance.text.Text
import java.time.format.DateTimeFormatter
import java.util.Locale
import com.nocheconfy.glaux.R

private fun horaTexto(minutos: Int) = "%d:%02d".format(minutos / 60, minutos % 60)

// =================== Hábitos (se marcan desde el widget) ===================

internal val claveHabito = ActionParameters.Key<String>("habito")

/** Al tocar un hábito en el widget: se marca (o desmarca) al momento. */
class MarcarHabitoAccion : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val id = parameters[claveHabito] ?: return
        DatosWidgets.alternarHabito(context, id)
        WidgetHabitos().updateAll(context)
        WidgetUnHabito().updateAll(context)
        WidgetDia().updateAll(context)
    }
}

class WidgetHabitos : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val habitos = DatosWidgets.habitosHoy(context)
        provideContent { ContenidoHabitos(context, colores, habitos) }
    }
}

@Composable
private fun ContenidoHabitos(context: Context, c: ColoresWidget, habitos: List<HabitoWidget>) {
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.superficie)
            .padding(horizontal = 16.dp, vertical = 14.dp)
            .clickable(abrirApp(context, "habitos")),
    ) {
        Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Row(modifier = GlanceModifier.defaultWeight()) {
                EtiquetaWidget(R.drawable.ic_w_local_fire_department, "Hábitos de hoy", c.acentoTexto)
            }
            if (habitos.isNotEmpty()) PildoraWidget("${habitos.count { it.hecho }} de ${habitos.size}", c.superficie2, c.texto)
        }
        if (habitos.isNotEmpty()) {
            Hueco(8)
            BarraWidget(habitos.count { it.hecho }.toFloat() / habitos.size, c.acentoTexto, c.superficie2)
        }
        Hueco(6)
        if (habitos.isEmpty()) {
            Text("Hoy no toca ningún hábito. Crea uno en Glaux › Semana › Hábitos.", style = estilo(c.textoSecundario, 13))
        } else {
            LazyColumn(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                items(habitos) { h ->
                    Row(
                        modifier = GlanceModifier
                            .fillMaxWidth()
                            .padding(vertical = 5.dp)
                            .clickable(actionRunCallback<MarcarHabitoAccion>(actionParametersOf(claveHabito to h.id))),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Box(
                            modifier = GlanceModifier
                                .size(26.dp)
                                .background(Color(if (h.hecho) c.acento else c.superficie2))
                                .cornerRadius(13.dp),
                            contentAlignment = Alignment.Center,
                        ) {
                            if (h.hecho) IconoWidget(R.drawable.ic_w_check, c.sobreAcento, tam = 16, descripcion = "Hecho")
                        }
                        Spacer(GlanceModifier.width(12.dp))
                        Text(
                            h.nombre,
                            style = estilo(if (h.hecho) c.textoSecundario else c.texto, 15, negrita = !h.hecho),
                            maxLines = 1,
                        )
                    }
                }
            }
        }
    }
}

class ReceptorWidgetHabitos : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetHabitos()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}

// =================== Mañana ===================

class WidgetManana : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val manana = DatosWidgets.manana(context)
        provideContent { ContenidoManana(context, colores, manana) }
    }
}

@Composable
private fun ContenidoManana(context: Context, c: ColoresWidget, m: MananaWidget?) {
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.superficie)
            .padding(horizontal = 16.dp, vertical = 14.dp)
            .clickable(abrirApp(context, "tareas")),
    ) {
        EtiquetaWidget(R.drawable.ic_w_bedtime, m?.etiqueta ?: "Mañana", c.acentoTexto)
        Text(m?.nombre?.takeIf { it.isNotEmpty() } ?: "Lo de mañana", style = estilo(c.texto, 16, negrita = true), maxLines = 1)
        Spacer(GlanceModifier.height(8.dp))
        when {
            m == null -> Text("Abre Glaux para ver aquí lo de mañana.", style = estilo(c.textoSecundario, 13))
            else -> {
                m.primera?.let { p ->
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        IconoWidget(R.drawable.ic_w_schedule, p.color ?: c.acentoTexto, tam = 16)
                        Spacer(GlanceModifier.width(8.dp))
                        Text("Empiezas con ${p.nombre} a las ${horaTexto(p.inicio)}", style = estilo(c.texto, 13), maxLines = 1)
                    }
                    Spacer(GlanceModifier.height(6.dp))
                }
                if (m.tareas.isEmpty()) {
                    Text("Nada pendiente para ese día.", style = estilo(c.textoSecundario, 13))
                } else {
                    LazyColumn(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                        items(m.tareas) { t ->
                            Row(
                                modifier = GlanceModifier.fillMaxWidth().padding(vertical = 3.dp).clickable(abrirApp(context, "tareas")),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                // El icono del tipo, como en la lista de tareas de la app.
                                Box(
                                    modifier = GlanceModifier.size(30.dp).background(Color(c.superficie2)).cornerRadius(15.dp),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    IconoWidget(
                                        when (t.tipo) {
                                            "Examen" -> R.drawable.ic_w_quiz
                                            "Entrega" -> R.drawable.ic_w_assignment_turned_in
                                            else -> R.drawable.ic_w_school
                                        },
                                        c.acentoTexto,
                                        tam = 16,
                                    )
                                }
                                Spacer(GlanceModifier.width(10.dp))
                                Column(modifier = GlanceModifier.defaultWeight()) {
                                    Text(t.titulo, style = estilo(c.texto, 14, negrita = true), maxLines = 1)
                                    Text(listOfNotNull(t.tipo, t.asignatura).joinToString(" · "), style = estilo(c.textoSecundario, 12), maxLines = 1)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

class ReceptorWidgetManana : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetManana()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}

// =================== Cuenta atrás (EBAU) ===================

class WidgetCuenta : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Single

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val cuenta = DatosWidgets.cuenta(context)
        provideContent { ContenidoCuenta(context, colores, cuenta) }
    }
}

@Composable
private fun ContenidoCuenta(context: Context, c: ColoresWidget, cuenta: CuentaWidget?) {
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.examenesFondo)
            .padding(16.dp)
            .clickable(abrirApp(context, "examenes")),
        verticalAlignment = Alignment.CenterVertically,
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        IconoWidget(R.drawable.ic_w_flag, c.examenesTexto, tam = 20)
        Hueco(2)
        if (cuenta == null) {
            Text("Cuenta atrás", style = estilo(c.examenesTexto, 14, negrita = true))
            Spacer(GlanceModifier.height(4.dp))
            Text("Ponla en Semana › Exámenes", style = estilo(c.examenesTexto, 12), maxLines = 2)
        } else {
            Text(cuenta.nombre, style = estilo(c.examenesTexto, 14, negrita = true), maxLines = 1)
            Text(
                when (cuenta.dias) {
                    0L -> "¡Hoy!"
                    else -> "${cuenta.dias}"
                },
                style = estilo(c.examenesTexto, 48, negrita = true),
            )
            Text(
                when (cuenta.dias) {
                    0L -> "¡Mucha suerte!"
                    1L -> "día"
                    else -> "días"
                },
                style = estilo(c.examenesTexto, 14, negrita = true),
            )
            Text(
                cuenta.fecha.format(DateTimeFormatter.ofPattern("d MMM yyyy", Locale("es", "ES"))).replace(".", ""),
                style = estilo(c.examenesTexto, 11),
            )
        }
    }
}

class ReceptorWidgetCuenta : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetCuenta()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}
