package com.nocheconfy.glaux.widgets

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Bundle
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.LocalSize
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.nocheconfy.glaux.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/** El icono de un hábito (las claves de lib/features/habitos/iconos_habito.dart). */
internal fun iconoHabito(clave: String): Int = when (clave) {
    "estudiar" -> R.drawable.ic_w_edit_note
    "leer" -> R.drawable.ic_w_auto_stories
    "agua" -> R.drawable.ic_w_water_drop
    "deporte" -> R.drawable.ic_w_directions_run
    "pasear" -> R.drawable.ic_w_directions_walk
    "gimnasio" -> R.drawable.ic_w_fitness_center
    "meditar" -> R.drawable.ic_w_self_improvement
    "dormir" -> R.drawable.ic_w_bedtime
    "comer" -> R.drawable.ic_w_restaurant
    "fruta" -> R.drawable.ic_w_nutrition
    "musica" -> R.drawable.ic_w_music_note
    "idiomas" -> R.drawable.ic_w_translate
    "desconectar" -> R.drawable.ic_w_phonelink_off
    "ordenar" -> R.drawable.ic_w_cleaning_services
    "diario" -> R.drawable.ic_w_history_edu
    "medicina" -> R.drawable.ic_w_medication
    else -> R.drawable.ic_w_check_circle
}

private fun centrado(color: Int, tam: Int, negrita: Boolean = false) = TextStyle(
    color = ColorProvider(Color(color)),
    fontSize = tam.sp,
    fontWeight = if (negrita) FontWeight.Bold else FontWeight.Normal,
    textAlign = TextAlign.Center,
)

/**
 * Widget de un solo hábito (2×2): al ponerlo se elige cuál, y con un toque se marca
 * como hecho hoy (se pone del color de acento). La app lo apunta al abrirse.
 */
class WidgetUnHabito : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val widgetId = GlanceAppWidgetManager(context).getAppWidgetId(id)
        val colores = DatosWidgets.colores(context)
        val habito = DatosWidgets.habitoDelWidget(context, widgetId)?.let { DatosWidgets.habito(context, it) }
        provideContent { ContenidoUnHabito(context, colores, widgetId, habito) }
    }
}

@Composable
private fun ContenidoUnHabito(context: Context, c: ColoresWidget, widgetId: Int, h: HabitoUnico?) {
    val pequeno = LocalSize.current.height < 100.dp
    val accion = when {
        h == null -> actionStartActivity(
            Intent(context, ConfigurarHabitoActivity::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        h.tocaHoy -> actionRunCallback<MarcarHabitoAccion>(actionParametersOf(claveHabito to h.id))
        else -> abrirApp(context, "habitos")
    }
    val hecho = h?.hecho == true
    // Hecho: la tarjeta se llena del acento; con cristal se queda el cristal y lo dice el círculo de plata.
    val lleno = hecho && !c.cristal
    val texto = if (lleno) c.sobreAcento else c.texto
    val secundario = if (lleno) c.sobreAcento else c.textoSecundario
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, if (lleno) c.acento else c.superficie)
            .padding(10.dp)
            .clickable(accion),
        verticalAlignment = Alignment.CenterVertically,
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        if (h == null) {
            IconoWidget(R.drawable.ic_w_local_fire_department, c.acentoTexto, tam = 28)
            Hueco(6)
            Text("Toca para elegir un hábito", style = centrado(c.texto, 13, negrita = true), maxLines = 2)
            return@Column
        }
        val lado = if (pequeno) 40 else 54
        Box(
            modifier = GlanceModifier
                .size(lado.dp)
                .background(Color(if (lleno) c.sobreAcento else if (hecho) c.acento else c.superficie2))
                .cornerRadius((lado / 2).dp),
            contentAlignment = Alignment.Center,
        ) {
            if (hecho) {
                IconoWidget(R.drawable.ic_w_check, if (lleno) c.acento else c.sobreAcento, tam = lado / 2 + 4, descripcion = "Hecho")
            } else {
                IconoWidget(iconoHabito(h.icono), if (h.tocaHoy) c.texto else c.textoSecundario, tam = lado / 2)
            }
        }
        Hueco(if (pequeno) 4 else 8)
        Text(h.nombre, style = centrado(texto, if (pequeno) 13 else 15, negrita = true), maxLines = if (pequeno) 1 else 2)
        if (!pequeno) {
            Hueco(2)
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconoWidget(R.drawable.ic_w_local_fire_department, secundario, tam = 13)
                Spacer(GlanceModifier.width(3.dp))
                Text(
                    when {
                        !h.tocaHoy -> "Hoy descansas"
                        h.racha == 1 -> "1 día"
                        else -> "${h.racha} días"
                    },
                    style = centrado(secundario, 12),
                    maxLines = 1,
                )
            }
        }
    }
}

class ReceptorWidgetUnHabito : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetUnHabito()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        appWidgetIds.forEach { DatosWidgets.olvidarHabitoDelWidget(context, it) }
    }
}

/**
 * Al poner el widget (o al "reconfigurarlo" manteniéndolo pulsado): la lista de tus hábitos
 * para elegir cuál enseña. Es un diálogo sobre la pantalla de inicio, sin abrir la app.
 */
class ConfigurarHabitoActivity : Activity() {
    private var widgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        widgetId = intent?.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        // Si se sale sin elegir, el widget no se pone.
        setResult(RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        val habitos = DatosWidgets.listaHabitos(this)
        val dialogo = AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert)
        if (habitos.isEmpty()) {
            dialogo.setTitle("Aún no tienes hábitos")
                .setMessage("Créalos en Glaux › Semana › Hábitos y vuelve a poner el widget.")
                .setPositiveButton("Vale") { _, _ -> finish() }
        } else {
            dialogo.setTitle("¿Qué hábito quieres en el widget?")
                .setItems(habitos.map { it.nombre }.toTypedArray()) { _, i -> elegir(habitos[i].id) }
        }
        dialogo.setOnCancelListener { finish() }.show()
    }

    private fun elegir(habito: String) {
        DatosWidgets.elegirHabitoDelWidget(this, widgetId, habito)
        val contexto = applicationContext
        val resultado = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
        CoroutineScope(Dispatchers.Main).launch {
            withContext(Dispatchers.Default) {
                runCatching { WidgetUnHabito().update(contexto, GlanceAppWidgetManager(contexto).getGlanceIdBy(widgetId)) }
            }
            setResult(RESULT_OK, resultado)
            finish()
        }
    }
}
