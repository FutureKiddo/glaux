package com.nocheconfy.glaux.widgets

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.AlarmManager
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.provider.AlarmClock
import android.text.format.DateFormat
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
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
import androidx.glance.text.TextDecoration
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.nocheconfy.glaux.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.coroutines.resume

// Los widgets que van con el resto del móvil (los del diseño «Mercurio»): tareas, tiempo y alarma.
// Con «Cristal y cromo» usan los glifos cromados (res/drawable-nodpi/w_*.png, hechos en Blender);
// si no, los iconos de la app tintados de su color.

private val DIAS = listOf("lun", "mar", "mié", "jue", "vie", "sáb", "dom")
private val MESES = listOf("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic")

/** «Hoy», «Mañana», «vie» (esta semana) o «12 dic». */
private fun diaCorto(fecha: LocalDate, hoy: LocalDate = LocalDate.now()): String {
    val dias = ChronoUnit.DAYS.between(hoy, fecha)
    return when {
        dias == 0L -> "Hoy"
        dias == 1L -> "Mañana"
        dias in 2..6 -> DIAS[fecha.dayOfWeek.value - 1]
        else -> "${fecha.dayOfMonth} ${MESES[fecha.monthValue - 1]}"
    }
}

/** Un glifo cromado (con cristal) o el icono de la app tintado. */
@Composable
private fun Glifo(c: ColoresWidget, cromo: Int, icono: Int, tam: Int, descripcion: String? = null) {
    if (c.cristal) {
        Image(ImageProvider(cromo), contentDescription = descripcion, modifier = GlanceModifier.size((tam + 8).dp))
    } else {
        IconoWidget(icono, c.acentoTexto, tam = tam, descripcion = descripcion)
    }
}

private fun cifra(color: Int, tam: Int) = TextStyle(
    color = ColorProvider(Color(color)),
    fontSize = tam.sp,
    fontWeight = FontWeight.Normal,
)

// =================== Tareas ===================

data class TareaPendiente(val id: String, val titulo: String, val fecha: LocalDate?, val marcada: Boolean)

/** Lo que manda la app (glaux.tareas) y lo marcado en el widget a la espera de que la app lo apunte. */
object DatosTareas {
    private const val PREFS = "HomeWidgetPreferences"
    private const val CLAVE = "glaux.tareas"
    private const val CLAVE_PENDIENTES = "glaux.tareasPendientes"

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun marcadas(context: Context): JSONObject =
        claveWidget(context, CLAVE_PENDIENTES)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()

    /** (cuántas quedan, las primeras) o null si la app aún no ha mandado nada. */
    fun lista(context: Context): Pair<Int, List<TareaPendiente>>? {
        val json = claveWidget(context, CLAVE)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val marcadas = marcadas(context)
        val arr = json.optJSONArray("lista") ?: JSONArray()
        val lista = (0 until arr.length()).map { arr.getJSONObject(it) }.map { o ->
            val id = o.getString("id")
            TareaPendiente(
                id = id,
                titulo = o.optString("titulo"),
                fecha = o.optString("fecha").takeIf { it.isNotEmpty() && it != "null" }
                    ?.let { runCatching { LocalDate.parse(it) }.getOrNull() },
                marcada = marcadas.optBoolean(id, false),
            )
        }
        val quedan = json.optInt("total", lista.size) - lista.count { it.marcada }
        return quedan.coerceAtLeast(0) to lista
    }

    /** Marca (o desmarca) una tarea; la app la apunta como hecha al abrirse. */
    fun alternar(context: Context, id: String) {
        val todas = marcadas(context)
        if (todas.optBoolean(id, false)) todas.remove(id) else todas.put(id, true)
        prefs(context).edit().putString(CLAVE_PENDIENTES, todas.toString()).apply()
    }

    /** Marca (o desmarca) una tarea sin mirar cómo estaba: las órdenes de Elysium (Elysium.kt). */
    fun marcar(context: Context, id: String, hecha: Boolean) {
        val todas = marcadas(context)
        if (hecha) todas.put(id, true) else todas.remove(id)
        prefs(context).edit().putString(CLAVE_PENDIENTES, todas.toString()).commit()
    }
}

internal val claveTarea = ActionParameters.Key<String>("tarea")

class MarcarTareaAccion : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val id = parameters[claveTarea] ?: return
        DatosTareas.alternar(context, id)
        WidgetTareas().updateAll(context)
        com.nocheconfy.glaux.Elysium.enviarTodo(context)
    }
}

/** Tareas (2×2 o más): lo pendiente con su círculo para marcarlo y el + para apuntar otra. */
class WidgetTareas : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val tareas = DatosTareas.lista(context)
        provideContent { ContenidoTareas(context, colores, tareas) }
    }
}

@Composable
private fun ContenidoTareas(context: Context, c: ColoresWidget, datos: Pair<Int, List<TareaPendiente>>?) {
    val ancho = LocalSize.current.width >= 200.dp
    Column(
        modifier = GlanceModifier
            .fillMaxSize()
            .fondoWidget(c, c.superficie)
            .padding(start = 18.dp, end = 8.dp, top = 8.dp, bottom = 10.dp),
    ) {
        Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text(
                "Tareas",
                style = estilo(c.texto, 17, negrita = true),
                maxLines = 1,
                modifier = GlanceModifier.defaultWeight().clickable(abrirApp(context, "tareas")),
            )
            Box(
                modifier = GlanceModifier.size(40.dp).clickable(abrirApp(context, "nuevaTarea")),
                contentAlignment = Alignment.Center,
            ) {
                Glifo(c, R.drawable.w_mas, R.drawable.ic_w_add, tam = 20, descripcion = "Nueva tarea")
            }
        }
        when {
            datos == null -> Text("Abre Glaux para ver aquí tus tareas.", style = estilo(c.textoSecundario, 13))
            datos.second.isEmpty() -> Text("Nada pendiente.", style = estilo(c.textoSecundario, 13))
            else -> LazyColumn(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                items(datos.second, itemId = { it.id.hashCode().toLong() }) { t ->
                    Row(modifier = GlanceModifier.fillMaxWidth().height(38.dp), verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = GlanceModifier
                                .size(30.dp)
                                .clickable(actionRunCallback<MarcarTareaAccion>(actionParametersOf(claveTarea to t.id))),
                            contentAlignment = Alignment.CenterStart,
                        ) {
                            IconoWidget(
                                if (t.marcada) R.drawable.ic_w_check_circle else R.drawable.ic_w_radio_button_unchecked,
                                if (t.marcada) c.acentoTexto else c.textoSecundario,
                                tam = 18,
                                descripcion = if (t.marcada) "Hecha" else "Marcar como hecha",
                            )
                        }
                        Text(
                            t.titulo,
                            style = TextStyle(
                                color = ColorProvider(Color(if (t.marcada) c.textoSecundario else c.texto)),
                                fontSize = 15.sp,
                                textDecoration = if (t.marcada) TextDecoration.LineThrough else TextDecoration.None,
                            ),
                            maxLines = 1,
                            modifier = GlanceModifier.defaultWeight().clickable(abrirApp(context, "tareas")),
                        )
                        if (ancho && t.fecha != null) {
                            Spacer(GlanceModifier.width(6.dp))
                            val atrasada = t.fecha.isBefore(LocalDate.now())
                            Text(
                                if (atrasada) "Atrasada" else diaCorto(t.fecha),
                                style = estilo(if (atrasada) c.texto else c.textoSecundario, 12, negrita = atrasada),
                                maxLines = 1,
                            )
                            Spacer(GlanceModifier.width(8.dp))
                        }
                    }
                }
            }
        }
    }
}

class ReceptorWidgetTareas : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetTareas()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}

// =================== Alarma ===================

/**
 * Alarma (2×2): la próxima alarma del móvil (la del Reloj o la de cualquier app que use
 * AlarmManager.setAlarmClock). Se redibuja cuando cambia (ReceptorCambioAlarma) y a medianoche.
 */
class WidgetAlarma : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val proxima = context.getSystemService(AlarmManager::class.java)?.nextAlarmClock?.triggerTime
        val formato = if (DateFormat.is24HourFormat(context)) "HH:mm" else "h:mm"
        provideContent { ContenidoAlarma(context, colores, proxima, formato) }
    }
}

@Composable
private fun ContenidoAlarma(context: Context, c: ColoresWidget, cuando: Long?, formato: String) {
    val pequeno = LocalSize.current.height < 100.dp
    val momento = cuando?.let { Instant.ofEpochMilli(it).atZone(ZoneId.systemDefault()) }
    val hora = momento?.let { java.time.format.DateTimeFormatter.ofPattern(formato).format(it) }
    val dia = momento?.let { diaCorto(it.toLocalDate()) }
    val abrirReloj = actionStartActivity(Intent(AlarmClock.ACTION_SHOW_ALARMS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    if (pequeno) {
        Row(
            modifier = GlanceModifier.fillMaxSize().fondoWidget(c, c.superficie).padding(horizontal = 14.dp).clickable(abrirReloj),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Glifo(c, R.drawable.w_alarma, if (hora == null) R.drawable.ic_w_alarm_off else R.drawable.ic_w_alarm, tam = 24)
            Spacer(GlanceModifier.width(10.dp))
            Column(modifier = GlanceModifier.defaultWeight()) {
                Text(hora ?: "Sin alarmas", style = cifra(c.texto, if (hora == null) 15 else 22), maxLines = 1)
                dia?.let { Text(it, style = estilo(c.textoSecundario, 12), maxLines = 1) }
            }
        }
        return
    }
    Column(
        modifier = GlanceModifier.fillMaxSize().fondoWidget(c, c.superficie).padding(18.dp).clickable(abrirReloj),
    ) {
        Glifo(c, R.drawable.w_alarma, if (hora == null) R.drawable.ic_w_alarm_off else R.drawable.ic_w_alarm, tam = 34, descripcion = "Alarma")
        Spacer(GlanceModifier.defaultWeight())
        if (hora == null) {
            Text("Sin alarmas", style = cifra(c.texto, 24), maxLines = 1)
            Text("Toca para poner una", style = estilo(c.textoSecundario, 14), maxLines = 1)
        } else {
            Text(hora, style = cifra(c.texto, 40), maxLines = 1)
            Text(dia ?: "", style = estilo(c.textoSecundario, 14), maxLines = 1)
        }
    }
}

class ReceptorWidgetAlarma : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetAlarma()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        RelojWidgets.programar(context)
    }
}

/** Cambió la próxima alarma (se puso, se quitó o acaba de sonar): se redibuja el widget. */
class ReceptorCambioAlarma : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != AlarmManager.ACTION_NEXT_ALARM_CLOCK_CHANGED) return
        val pendiente = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                WidgetAlarma().updateAll(context)
            } finally {
                pendiente.finish()
            }
        }
    }
}

// =================== Tiempo ===================

/**
 * El tiempo de donde estás, de Open-Meteo (gratis y sin cuenta). Lo único que sale del móvil es la
 * ubicación redondeada a dos decimales (~1 km). La ubicación se coge al tocar el widget o con la
 * última que tenga el móvil; el tiempo se baja cada media hora como mucho.
 */
object Tiempo {
    private const val PREFS = "lucero_tiempo"
    private const val CADA = 25 * 60 * 1000L

    data class Datos(val temp: Int, val codigo: Int, val dia: Boolean, val max: Int?, val min: Int?, val cuando: Long)

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun permiso(context: Context) =
        context.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    fun hayUbicacion(context: Context) = prefs(context).contains("lat")

    /** Se está bajando ahora (tras tocar el widget); caduca sola a los 20 s por si algo falla. */
    fun cargando(context: Context) = System.currentTimeMillis() - prefs(context).getLong("cargando", 0) < 20_000

    fun marcarCargando(context: Context, si: Boolean) {
        prefs(context).edit().putLong("cargando", if (si) System.currentTimeMillis() else 0).apply()
    }

    fun leer(context: Context): Datos? {
        val p = prefs(context)
        if (!p.contains("temp")) return null
        return Datos(
            temp = p.getInt("temp", 0),
            codigo = p.getInt("codigo", 0),
            dia = p.getBoolean("dia", true),
            max = if (p.contains("max")) p.getInt("max", 0) else null,
            min = if (p.contains("min")) p.getInt("min", 0) else null,
            cuando = p.getLong("cuando", 0),
        )
    }

    fun guardarUbicacion(context: Context, l: Location) {
        prefs(context).edit()
            .putFloat("lat", Math.round(l.latitude * 100) / 100f)
            .putFloat("lon", Math.round(l.longitude * 100) / 100f)
            .apply()
    }

    @SuppressLint("MissingPermission")
    fun ultimaUbicacion(context: Context): Location? {
        if (!permiso(context)) return null
        val lm = context.getSystemService(LocationManager::class.java) ?: return null
        val proveedores = buildList {
            if (Build.VERSION.SDK_INT >= 31) add(LocationManager.FUSED_PROVIDER)
            add(LocationManager.NETWORK_PROVIDER)
            add(LocationManager.PASSIVE_PROVIDER)
        }
        return proveedores.mapNotNull { runCatching { lm.getLastKnownLocation(it) }.getOrNull() }.maxByOrNull { it.time }
    }

    /** Con la app delante (la actividad del toque): pide una ubicación nueva, como mucho 5 s. */
    @SuppressLint("MissingPermission")
    suspend fun ubicacionNueva(context: Context): Location? {
        if (!permiso(context) || Build.VERSION.SDK_INT < 30) return ultimaUbicacion(context)
        val lm = context.getSystemService(LocationManager::class.java) ?: return null
        val proveedor = when {
            Build.VERSION.SDK_INT >= 31 && lm.isProviderEnabled(LocationManager.FUSED_PROVIDER) -> LocationManager.FUSED_PROVIDER
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            else -> return ultimaUbicacion(context)
        }
        val nueva = withTimeoutOrNull(5000) {
            suspendCancellableCoroutine<Location?> { cont ->
                runCatching {
                    lm.getCurrentLocation(proveedor, null, context.mainExecutor) { if (cont.isActive) cont.resume(it) }
                }.onFailure { if (cont.isActive) cont.resume(null) }
            }
        }
        return nueva ?: ultimaUbicacion(context)
    }

    /** Baja el tiempo de la ubicación guardada (si hace falta) y redibuja. */
    suspend fun actualizar(context: Context, forzar: Boolean = false) {
        val p = prefs(context)
        // La última ubicación del móvil, por si te has movido (sin pedir una nueva: eso solo con la app delante).
        ultimaUbicacion(context)?.let { guardarUbicacion(context, it) }
        if (!p.contains("lat")) {
            WidgetTiempo().updateAll(context)
            return
        }
        if (!forzar && System.currentTimeMillis() - p.getLong("cuando", 0) < CADA) return
        val lat = p.getFloat("lat", 0f)
        val lon = p.getFloat("lon", 0f)
        val datos = withContext(Dispatchers.IO) {
            runCatching {
                val url = URL(
                    String.format(
                        Locale.US,
                        "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f" +
                            "&current=temperature_2m,weather_code,is_day" +
                            "&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1",
                        lat, lon,
                    ),
                )
                val con = url.openConnection() as HttpURLConnection
                con.connectTimeout = 8000
                con.readTimeout = 8000
                try {
                    JSONObject(con.inputStream.bufferedReader().readText())
                } finally {
                    con.disconnect()
                }
            }.getOrNull()
        }
        if (datos != null) {
            val ahora = datos.optJSONObject("current")
            val diario = datos.optJSONObject("daily")
            if (ahora != null) {
                val e = p.edit()
                    .putInt("temp", Math.round(ahora.optDouble("temperature_2m")).toInt())
                    .putInt("codigo", ahora.optInt("weather_code"))
                    .putBoolean("dia", ahora.optInt("is_day", 1) == 1)
                    .putLong("cuando", System.currentTimeMillis())
                diario?.optJSONArray("temperature_2m_max")?.optDouble(0)?.takeIf { !it.isNaN() }
                    ?.let { e.putInt("max", Math.round(it).toInt()) }
                diario?.optJSONArray("temperature_2m_min")?.optDouble(0)?.takeIf { !it.isNaN() }
                    ?.let { e.putInt("min", Math.round(it).toInt()) }
                e.apply()
            }
        }
        WidgetTiempo().updateAll(context)
    }

    /** Códigos WMO de Open-Meteo, en palabras. */
    fun descripcion(codigo: Int): String = when (codigo) {
        0 -> "Despejado"
        1 -> "Casi despejado"
        2 -> "Algo nuboso"
        3 -> "Nublado"
        45, 48 -> "Niebla"
        51, 53, 55 -> "Llovizna"
        56, 57 -> "Llovizna helada"
        61 -> "Lluvia débil"
        63 -> "Lluvia"
        65 -> "Lluvia fuerte"
        66, 67 -> "Lluvia helada"
        71, 73, 75, 77 -> "Nieve"
        80, 81, 82 -> "Chubascos"
        85, 86 -> "Chubascos de nieve"
        95 -> "Tormenta"
        96, 99 -> "Tormenta con granizo"
        else -> "—"
    }

    /** (glifo cromado, icono de la app) para ese tiempo. */
    fun glifos(codigo: Int, dia: Boolean): Pair<Int, Int> = when (codigo) {
        0, 1 -> if (dia) R.drawable.w_sol to R.drawable.ic_w_sunny else R.drawable.w_luna to R.drawable.ic_w_clear_night
        2 -> if (dia) R.drawable.w_solnube to R.drawable.ic_w_partly_cloudy_day
        else R.drawable.w_lunanube to R.drawable.ic_w_partly_cloudy_night
        3 -> R.drawable.w_nublado to R.drawable.ic_w_cloud
        45, 48 -> R.drawable.w_niebla to R.drawable.ic_w_foggy
        71, 73, 75, 77, 85, 86 -> R.drawable.w_nieve to R.drawable.ic_w_weather_snowy
        95, 96, 99 -> R.drawable.w_tormenta to R.drawable.ic_w_thunderstorm
        else -> R.drawable.w_lluvia to R.drawable.ic_w_rainy
    }
}

/** Tiempo (2×2): el glifo, la temperatura y cómo está el cielo. */
class WidgetTiempo : GlanceAppWidget() {
    override val sizeMode: SizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val colores = DatosWidgets.colores(context)
        val datos = Tiempo.leer(context)
        val sinPermiso = !Tiempo.permiso(context) && !Tiempo.hayUbicacion(context)
        val cargando = Tiempo.cargando(context)
        provideContent { ContenidoTiempo(context, colores, datos, sinPermiso, cargando) }
    }
}

@Composable
private fun ContenidoTiempo(context: Context, c: ColoresWidget, d: Tiempo.Datos?, sinPermiso: Boolean, cargando: Boolean) {
    // Con permiso y ubicación, tocar lo actualiza sin abrir nada; si no, la actividad invisible pide el permiso.
    val tocar = if (Tiempo.permiso(context) && Tiempo.hayUbicacion(context)) {
        actionRunCallback<ActualizarTiempoAccion>()
    } else {
        actionStartActivity(Intent(context, TiempoActivity::class.java))
    }
    val pequeno = LocalSize.current.height < 100.dp
    if (d == null) {
        Column(
            modifier = GlanceModifier.fillMaxSize().fondoWidget(c, c.superficie).padding(18.dp).clickable(tocar),
        ) {
            if (!pequeno) {
                Glifo(c, R.drawable.w_solnube, R.drawable.ic_w_location_on, tam = 36)
                Spacer(GlanceModifier.defaultWeight())
            }
            Text("Tiempo", style = estilo(c.texto, 16, negrita = true), maxLines = 1)
            Text(
                when {
                    cargando -> "Cargando…"
                    sinPermiso -> "Toca para ver el de donde estás"
                    else -> "Toca para cargarlo"
                },
                style = estilo(c.textoSecundario, 13),
                maxLines = 2,
            )
        }
        return
    }
    val (cromo, icono) = Tiempo.glifos(d.codigo, d.dia)
    val viejo = System.currentTimeMillis() - d.cuando > 3 * 60 * 60 * 1000L
    val detalle = when {
        cargando -> "Actualizando…"
        viejo -> "${Tiempo.descripcion(d.codigo)} · hace rato"
        else -> Tiempo.descripcion(d.codigo)
    }
    if (pequeno) {
        Row(
            modifier = GlanceModifier.fillMaxSize().fondoWidget(c, c.superficie).padding(horizontal = 14.dp).clickable(tocar),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Glifo(c, cromo, icono, tam = 24)
            Spacer(GlanceModifier.width(10.dp))
            Column(modifier = GlanceModifier.defaultWeight()) {
                Text("${d.temp}°", style = cifra(c.texto, 22), maxLines = 1)
                Text(detalle, style = estilo(c.textoSecundario, 12), maxLines = 1)
            }
        }
        return
    }
    Column(modifier = GlanceModifier.fillMaxSize().fondoWidget(c, c.superficie).padding(18.dp).clickable(tocar)) {
        Glifo(c, cromo, icono, tam = 36, descripcion = Tiempo.descripcion(d.codigo))
        Spacer(GlanceModifier.defaultWeight())
        Text("${d.temp}°", style = cifra(c.texto, 40), maxLines = 1)
        Text(detalle, style = estilo(c.textoSecundario, 14), maxLines = 1)
    }
}

class ReceptorWidgetTiempo : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WidgetTiempo()

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        super.onUpdate(context, appWidgetManager, appWidgetIds)
        // Cada media hora (updatePeriodMillis) o cuando la app redibuja los widgets: el tiempo, si toca.
        context.sendBroadcast(Intent(context, TiempoReceiver::class.java))
    }
}

/** Tocar el widget con todo listo: «Actualizando…» y el tiempo de ahora, sin abrir nada. */
class ActualizarTiempoAccion : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        Tiempo.marcarCargando(context, true)
        WidgetTiempo().updateAll(context)
        try {
            Tiempo.actualizar(context, forzar = true)
        } finally {
            Tiempo.marcarCargando(context, false)
            WidgetTiempo().updateAll(context)
        }
    }
}

/** Baja el tiempo en segundo plano (con goAsync: tarda un segundo o dos). */
class TiempoReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pendiente = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                Tiempo.actualizar(context, forzar = intent.getBooleanExtra(FORZAR, false))
            } finally {
                pendiente.finish()
            }
        }
    }

    companion object {
        const val FORZAR = "forzar"
    }
}

/**
 * Al tocar el widget del tiempo: pide permiso de ubicación aproximada (la primera vez), coge
 * dónde estás y lo actualiza. Es invisible y se cierra enseguida.
 */
class TiempoActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Tiempo.permiso(this)) seguir() else requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), 1)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) seguir() else finish()
    }

    private fun seguir() {
        val contexto = applicationContext
        CoroutineScope(Dispatchers.Main).launch {
            Tiempo.ubicacionNueva(contexto)?.let { Tiempo.guardarUbicacion(contexto, it) }
            contexto.sendBroadcast(Intent(contexto, TiempoReceiver::class.java).putExtra(TiempoReceiver.FORZAR, true))
            finish()
        }
    }
}
