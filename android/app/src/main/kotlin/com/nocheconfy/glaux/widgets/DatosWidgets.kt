package com.nocheconfy.glaux.widgets

import android.content.Context
import com.nocheconfy.glaux.IconoApp
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime
import java.time.ZoneId
import java.time.temporal.ChronoUnit

/** Colores del tema que toca ahora (claro de día, oscuro de noche). */
data class ColoresWidget(
    val oscuro: Boolean,
    val fondo: Int,
    val superficie: Int,
    val superficie2: Int,
    val texto: Int,
    val textoSecundario: Int,
    val acento: Int,
    val acentoTexto: Int,
    val sobreAcento: Int,
    val clasesFondo: Int,
    val clasesTexto: Int,
    val examenesFondo: Int,
    val examenesTexto: Int,
    /** Estilo «Cristal y cromo»: la tarjeta es el cristal oscuro con filo de plata (R.drawable.w_cristal). */
    val cristal: Boolean = false,
)

/** Lo que enseña el widget grande en un rato del día. */
data class Tramo(
    val desde: Int,
    val hasta: Int,
    val noche: Boolean,
    val etiqueta: String,
    val titulo: String,
    val detalle: String?,
    val siguiente: String?,
    val color: Int?,
)

data class HabitoWidget(val id: String, val nombre: String, val hecho: Boolean)

/** Un hábito de la lista completa (para elegir el del widget de un solo hábito). */
data class HabitoDeLista(val id: String, val nombre: String, val icono: String, val racha: Int, val hechoHoy: Boolean)

/** Lo que enseña el widget de un solo hábito. */
data class HabitoUnico(val id: String, val nombre: String, val icono: String, val racha: Int, val hecho: Boolean, val tocaHoy: Boolean)

/** Una tarea para el widget de "Mañana". */
data class TareaWidget(val titulo: String, val tipo: String, val asignatura: String?)

/** Lo que enseña el widget de "Mañana". */
data class MananaWidget(val etiqueta: String, val nombre: String, val primera: ClaseWidget?, val tareas: List<TareaWidget>)

/** La cuenta atrás especial (EBAU...). */
data class CuentaWidget(val nombre: String, val dias: Long, val fecha: LocalDate)

data class ExamenWidget(val titulo: String, val asignatura: String?, val dias: Long, val tipo: String)

/** Una clase para el widget del horario. */
data class ClaseWidget(val inicio: Int, val fin: Int, val nombre: String, val aula: String?, val color: Int?)

/** El día que enseña el widget del horario (hoy o, si ya acabaron las clases, el siguiente con clase). */
data class DiaHorarioWidget(
    val etiqueta: String,
    val nombre: String,
    val esHoy: Boolean,
    val clases: List<ClaseWidget>,
    val recreos: List<Pair<Int, Int>>,
)

/** Una fila del widget «Hoy»: una clase (con su hora y aula) o algo que hay que tener hecho ese día. */
data class FilaAgenda(val hora: String?, val titulo: String, val detalle: String?, val ahora: Boolean)

/** El día que enseña el widget «Hoy» (hoy, o el siguiente con algo si hoy ya no queda nada). */
data class AgendaWidget(val etiqueta: String, val fecha: LocalDate, val filas: List<FilaAgenda>)

data class PomodoroWidget(val enMarcha: Boolean, val enPausa: Boolean, val fase: String, val fin: Long?, val minutos: Int, val asignatura: String?)

/**
 * Lee los datos que guarda la app (lib/widgets_android/widgets_android.dart)
 * con home_widget, en las preferencias "HomeWidgetPreferences".
 */
/**
 * Lee una clave de las que manda la app a los widgets («glaux.plan», «glaux.tareas»...). Hasta que la app
 * las escribe por primera vez tras actualizarse o mudarse, valen las de antes («lucero.plan»...).
 */
fun claveWidget(context: Context, clave: String): String? {
    val p = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
    return p.getString(clave, null) ?: if (clave.startsWith("glaux.")) p.getString("lucero." + clave.removePrefix("glaux."), null) else null
}

object DatosWidgets {
    private fun texto(context: Context, clave: String): String? = claveWidget(context, clave)

    private fun color(texto: String?, porDefecto: String): Int =
        runCatching { android.graphics.Color.parseColor(texto ?: porDefecto) }
            .getOrElse { android.graphics.Color.parseColor(porDefecto) }

    private fun minutoAhora(): Int {
        val t = LocalTime.now()
        return t.hour * 60 + t.minute
    }

    fun colores(context: Context): ColoresWidget {
        val oscuro = IconoApp.temaOscuro(context)
        val estilo = texto(context, "glaux.coloresWidget")
        // Cromo es lo de por defecto (también antes de que la app lo haya dicho).
        if (estilo == null || estilo == "cromo") return CROMO
        if (estilo == "fondo" && android.os.Build.VERSION.SDK_INT >= 31) {
            return coloresDelFondo(context, oscuro)
        }
        val json = texto(context, "glaux.colores")?.let {
            runCatching { JSONObject(it).getJSONObject(if (oscuro) "oscuro" else "claro") }.getOrNull()
        }
        fun c(clave: String, noche: String, dia: String) =
            color(json?.optString(clave)?.takeIf { it.isNotEmpty() }, if (oscuro) noche else dia)
        return ColoresWidget(
            oscuro = oscuro,
            fondo = c("fondo", "#FF17151C", "#FFF4EFE7"),
            superficie = c("superficie", "#FF221F2A", "#FFFFFBF5"),
            superficie2 = c("superficie2", "#FF2C2836", "#FFEDE6DB"),
            texto = c("texto", "#FFF3EFE8", "#FF221F2A"),
            textoSecundario = c("textoSecundario", "#FFA8A1B3", "#FF5C5566"),
            acento = c("acento", "#FFD6F27C", "#FFC3E35A"),
            acentoTexto = c("acentoTexto", "#FFD6F27C", "#FF4A650A"),
            sobreAcento = c("sobreAcento", "#FF17151C", "#FF17151C"),
            clasesFondo = c("clasesFondo", "#FF3A2A26", "#FFFFE4D4"),
            clasesTexto = c("clasesTexto", "#FFFFD3B8", "#FF7A3A1E"),
            examenesFondo = c("examenesFondo", "#FF2A2740", "#FFE6E2FF"),
            examenesTexto = c("examenesTexto", "#FFC9C2FF", "#FF463C9E"),
        )
    }

    /** Cristal y cromo: siempre oscuro, letras y acentos de plata (los de los widgets de Apolus y Gym). */
    private val CROMO = ColoresWidget(
        oscuro = true,
        fondo = 0xFF0A0A0D.toInt(),
        superficie = 0xFF16161B.toInt(),
        superficie2 = 0xFF2C2C32.toInt(),
        texto = 0xFFE2E4EA.toInt(),
        textoSecundario = 0xFF8C8E96.toInt(),
        acento = 0xFFD9DBE2.toInt(),
        acentoTexto = 0xFFC9CBD3.toInt(),
        sobreAcento = 0xFF141418.toInt(),
        clasesFondo = 0xFF2C2C32.toInt(),
        clasesTexto = 0xFFE2E4EA.toInt(),
        examenesFondo = 0xFF2C2C32.toInt(),
        examenesTexto = 0xFFE2E4EA.toInt(),
        cristal = true,
    )

    /** Colores sacados del fondo de pantalla (los de Material You del sistema). */
    @android.annotation.TargetApi(31)
    private fun coloresDelFondo(context: Context, oscuro: Boolean): ColoresWidget {
        fun c(claro: Int, noche: Int) = context.getColor(if (oscuro) noche else claro)
        return ColoresWidget(
            oscuro = oscuro,
            fondo = c(android.R.color.system_neutral1_50, android.R.color.system_neutral1_900),
            superficie = c(android.R.color.system_neutral1_10, android.R.color.system_neutral1_800),
            superficie2 = c(android.R.color.system_neutral2_100, android.R.color.system_neutral2_700),
            texto = c(android.R.color.system_neutral1_900, android.R.color.system_neutral1_50),
            textoSecundario = c(android.R.color.system_neutral2_700, android.R.color.system_neutral2_200),
            acento = c(android.R.color.system_accent1_200, android.R.color.system_accent1_200),
            acentoTexto = c(android.R.color.system_accent1_700, android.R.color.system_accent1_200),
            sobreAcento = c(android.R.color.system_accent1_900, android.R.color.system_accent1_900),
            clasesFondo = c(android.R.color.system_accent2_100, android.R.color.system_accent2_800),
            clasesTexto = c(android.R.color.system_accent2_900, android.R.color.system_accent2_100),
            examenesFondo = c(android.R.color.system_accent3_100, android.R.color.system_accent3_800),
            examenesTexto = c(android.R.color.system_accent3_900, android.R.color.system_accent3_100),
        )
    }

    private fun diaDeHoy(context: Context): JSONObject? = texto(context, "glaux.plan")?.let {
        runCatching { JSONObject(it).optJSONObject(LocalDate.now().toString()) }.getOrNull()
    }

    /** El tramo de ahora (null si la app aún no ha mandado el plan de hoy). */
    fun tramoActual(context: Context): Tramo? {
        val tramos = diaDeHoy(context)?.optJSONArray("tramos") ?: return null
        val m = minutoAhora()
        val oscuro = IconoApp.temaOscuro(context)
        for (i in 0 until tramos.length()) {
            val t = tramos.getJSONObject(i)
            if (m >= t.getInt("desde") && m < t.getInt("hasta")) {
                val colorTexto = t.optString(if (oscuro) "colorOscuro" else "colorClaro").takeIf { it.isNotEmpty() }
                return Tramo(
                    desde = t.getInt("desde"),
                    hasta = t.getInt("hasta"),
                    noche = t.optBoolean("noche"),
                    etiqueta = t.optString("etiqueta"),
                    titulo = t.optString("titulo"),
                    detalle = t.optString("detalle").takeIf { it.isNotEmpty() && it != "null" },
                    siguiente = t.optString("siguiente").takeIf { it.isNotEmpty() && it != "null" },
                    color = colorTexto?.let { color(it, "#00000000") },
                )
            }
        }
        return null
    }

    /**
     * El horario que toca enseñar: el de hoy mientras queden clases; si ya
     * terminaron (o hoy no hay), el del siguiente día con clase. null si la
     * app aún no ha mandado datos.
     */
    fun horarioParaMostrar(context: Context): DiaHorarioWidget? {
        val plan = texto(context, "glaux.plan")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val hoy = LocalDate.now()
        val m = minutoAhora()
        val oscuro = IconoApp.temaOscuro(context)
        for (i in 0L..6L) {
            val fecha = hoy.plusDays(i)
            val dia = plan.optJSONObject(fecha.toString()) ?: continue
            val lista = dia.optJSONArray("clases") ?: continue
            val clases = (0 until lista.length()).map {
                val c = lista.getJSONObject(it)
                ClaseWidget(
                    inicio = c.getInt("inicio"),
                    fin = c.getInt("fin"),
                    nombre = c.optString("nombre"),
                    aula = c.optString("aula").takeIf { a -> a.isNotEmpty() && a != "null" },
                    color = c.optString(if (oscuro) "colorOscuro" else "colorClaro").takeIf { x -> x.isNotEmpty() }
                        ?.let { x -> color(x, "#00000000") },
                )
            }
            if (clases.isEmpty()) continue
            if (i == 0L && m >= clases.last().fin) continue // hoy ya se acabó: el siguiente día
            val recreos = dia.optJSONArray("recreos")?.let { r ->
                (0 until r.length()).map { k -> r.getJSONObject(k).let { it.getInt("inicio") to it.getInt("fin") } }
            } ?: emptyList()
            val etiqueta = when (i) {
                0L -> "Hoy"
                1L -> "Mañana"
                else -> "El " + fecha.dayOfWeek.getDisplayName(java.time.format.TextStyle.FULL, java.util.Locale("es", "ES"))
            }
            return DiaHorarioWidget(etiqueta, dia.optString("nombre"), i == 0L, clases, recreos)
        }
        return DiaHorarioWidget("Sin clases", "Nada a la vista", false, emptyList(), emptyList())
    }

    /**
     * Para el widget «Hoy»: las clases que quedan hoy (la de ahora incluida) y lo que hay que tener
     * hecho para hoy; si hoy ya no queda nada, el siguiente día que tenga algo.
     */
    fun agenda(context: Context): AgendaWidget? {
        val plan = texto(context, "glaux.plan")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val hoy = LocalDate.now()
        val m = minutoAhora()
        fun hhmm(min: Int) = "%02d:%02d".format(min / 60, min % 60)
        for (i in 0L..6L) {
            val fecha = hoy.plusDays(i)
            val dia = plan.optJSONObject(fecha.toString()) ?: continue
            val filas = mutableListOf<FilaAgenda>()
            dia.optJSONArray("clases")?.let { lista ->
                for (k in 0 until lista.length()) {
                    val c = lista.getJSONObject(k)
                    val inicio = c.getInt("inicio")
                    val fin = c.getInt("fin")
                    if (i == 0L && fin <= m) continue // ya pasó
                    filas += FilaAgenda(
                        hora = hhmm(inicio),
                        titulo = c.optString("nombre"),
                        detalle = c.optString("aula").takeIf { it.isNotEmpty() && it != "null" },
                        ahora = i == 0L && m >= inicio,
                    )
                }
            }
            dia.optJSONArray("tareas")?.let { lista ->
                for (k in 0 until lista.length()) {
                    val t = lista.getJSONObject(k)
                    filas += FilaAgenda(null, t.optString("titulo"), t.optString("tipo").takeIf { it.isNotEmpty() }, false)
                }
            }
            if (filas.isEmpty()) continue
            val etiqueta = when (i) {
                0L -> "Hoy"
                1L -> "Mañana"
                else -> fecha.dayOfWeek.getDisplayName(java.time.format.TextStyle.FULL, java.util.Locale("es", "ES"))
                    .replaceFirstChar { it.uppercase() }
            }
            return AgendaWidget(etiqueta, fecha, filas)
        }
        return AgendaWidget("Hoy", hoy, emptyList())
    }

    fun habitosHoy(context: Context): List<HabitoWidget> {
        val lista = diaDeHoy(context)?.optJSONArray("habitos") ?: return emptyList()
        val cambios = habitosPendientes(context).optJSONObject(LocalDate.now().toString())
        return (0 until lista.length()).map {
            val h = lista.getJSONObject(it)
            val id = h.optString("id")
            // Lo marcado en el widget (aún sin pasar a la app) manda.
            val hecho = if (cambios != null && cambios.has(id)) cambios.getBoolean(id) else h.optBoolean("hecho")
            HabitoWidget(id, h.optString("nombre"), hecho)
        }
    }

    /** Todos los hábitos, con la racha que calculó la app (y el día en que la calculó). */
    private fun habitosApp(context: Context): Pair<String?, List<HabitoDeLista>> {
        val j = texto(context, "glaux.habitos")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null to emptyList()
        val lista = j.optJSONArray("lista") ?: JSONArray()
        return j.optString("fecha").takeIf { it.isNotEmpty() } to (0 until lista.length()).map {
            val h = lista.getJSONObject(it)
            HabitoDeLista(h.optString("id"), h.optString("nombre"), h.optString("icono"), h.optInt("racha"), h.optBoolean("hechoHoy"))
        }
    }

    fun listaHabitos(context: Context): List<HabitoDeLista> = habitosApp(context).second

    /** Un hábito para su widget: si toca hoy y si está hecho (con lo marcado en los widgets), y su racha. */
    fun habito(context: Context, id: String): HabitoUnico? {
        val (fecha, lista) = habitosApp(context)
        val base = lista.firstOrNull { it.id == id } ?: return null
        val deHoy = habitosHoy(context).firstOrNull { it.id == id }
        val hecho = deHoy?.hecho ?: false
        // La racha de la app no cuenta lo marcado desde el widget después.
        val hechoApp = fecha == LocalDate.now().toString() && base.hechoHoy
        val racha = base.racha + (if (hecho && !hechoApp) 1 else 0) - (if (!hecho && hechoApp) 1 else 0)
        return HabitoUnico(id, base.nombre, base.icono, racha.coerceAtLeast(0), hecho, deHoy != null)
    }

    // Qué hábito enseña cada widget de un solo hábito (solo lo usa la parte nativa).
    private fun prefsNativas(context: Context) = context.getSharedPreferences("LuceroWidgets", Context.MODE_PRIVATE)

    fun habitoDelWidget(context: Context, widgetId: Int): String? = prefsNativas(context).getString("habito.$widgetId", null)

    fun elegirHabitoDelWidget(context: Context, widgetId: Int, habito: String) =
        prefsNativas(context).edit().putString("habito.$widgetId", habito).apply()

    fun olvidarHabitoDelWidget(context: Context, widgetId: Int) = prefsNativas(context).edit().remove("habito.$widgetId").apply()

    private const val CLAVE_PENDIENTES = "glaux.habitosPendientes"

    private fun habitosPendientes(context: Context): JSONObject =
        texto(context, CLAVE_PENDIENTES)?.let { runCatching { JSONObject(it) }.getOrNull() } ?: JSONObject()

    /** Marca o desmarca un hábito de hoy desde el widget. La app lo apunta al abrirse. */
    fun alternarHabito(context: Context, id: String) {
        val actual = habitosHoy(context).firstOrNull { it.id == id } ?: return
        val todos = habitosPendientes(context)
        val hoy = LocalDate.now().toString()
        val deHoy = todos.optJSONObject(hoy) ?: JSONObject()
        deHoy.put(id, !actual.hecho)
        todos.put(hoy, deHoy)
        context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE).edit()
            .putString(CLAVE_PENDIENTES, todos.toString()).apply()
    }

    /** El próximo día con clase (o mañana): su primera clase y lo que hay que tener hecho. */
    fun manana(context: Context): MananaWidget? {
        val plan = texto(context, "glaux.plan")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val hoy = LocalDate.now()
        val oscuro = IconoApp.temaOscuro(context)
        // Mañana; si mañana no hay clase ni tareas, el siguiente día que tenga algo.
        for (i in 1L..6L) {
            val fecha = hoy.plusDays(i)
            val dia = plan.optJSONObject(fecha.toString()) ?: continue
            val clases = dia.optJSONArray("clases")
            val tareas = dia.optJSONArray("tareas")
            val hayClases = clases != null && clases.length() > 0
            val hayTareas = tareas != null && tareas.length() > 0
            if (i > 1 && !hayClases && !hayTareas) continue
            val primera = if (hayClases) clases!!.getJSONObject(0).let { c ->
                ClaseWidget(
                    inicio = c.getInt("inicio"),
                    fin = c.getInt("fin"),
                    nombre = c.optString("nombre"),
                    aula = c.optString("aula").takeIf { a -> a.isNotEmpty() && a != "null" },
                    color = c.optString(if (oscuro) "colorOscuro" else "colorClaro").takeIf { x -> x.isNotEmpty() }
                        ?.let { x -> color(x, "#00000000") },
                )
            } else null
            val lista = if (hayTareas) (0 until tareas!!.length()).map { k ->
                tareas.getJSONObject(k).let {
                    TareaWidget(it.optString("titulo"), it.optString("tipo"), it.optString("asignatura").takeIf { a -> a.isNotEmpty() && a != "null" })
                }
            } else emptyList()
            val etiqueta = when (i) {
                1L -> "Mañana"
                else -> "El " + fecha.dayOfWeek.getDisplayName(java.time.format.TextStyle.FULL, java.util.Locale("es", "ES"))
            }
            return MananaWidget(etiqueta, dia.optString("nombre"), primera, lista)
        }
        return MananaWidget("Mañana", "", null, emptyList())
    }

    /** La cuenta atrás (EBAU...) con los días que faltan, o null si no hay. */
    fun cuenta(context: Context): CuentaWidget? {
        val j = texto(context, "glaux.cuenta")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val fecha = runCatching { LocalDate.parse(j.getString("fecha")) }.getOrNull() ?: return null
        val dias = ChronoUnit.DAYS.between(LocalDate.now(), fecha)
        if (dias < 0) return null
        return CuentaWidget(j.optString("nombre", "EBAU"), dias, fecha)
    }

    /** El próximo examen o entrega desde hoy (los días se cuentan aquí, así no se queda viejo). */
    fun proximoExamen(context: Context): ExamenWidget? {
        val lista = texto(context, "glaux.examenes")?.let { runCatching { JSONArray(it) }.getOrNull() } ?: return null
        val hoy = LocalDate.now()
        for (i in 0 until lista.length()) {
            val e = lista.getJSONObject(i)
            val fecha = runCatching { LocalDate.parse(e.getString("fecha")) }.getOrNull() ?: continue
            if (fecha.isBefore(hoy)) continue
            return ExamenWidget(
                titulo = e.optString("titulo"),
                asignatura = e.optString("asignatura").takeIf { it.isNotEmpty() && it != "null" },
                dias = ChronoUnit.DAYS.between(hoy, fecha),
                tipo = e.optString("tipo", "Examen"),
            )
        }
        return null
    }

    fun pomodoro(context: Context): PomodoroWidget? {
        val p = texto(context, "glaux.pomodoro")?.let { runCatching { JSONObject(it) }.getOrNull() } ?: return null
        val fin = if (p.isNull("fin")) null else p.optLong("fin")
        // Si ya pasó la hora de fin y la app no está abierta, la fase ha terminado.
        val enMarcha = p.optString("estado") == "marcha" && (fin ?: 0) > System.currentTimeMillis()
        return PomodoroWidget(
            enMarcha = enMarcha,
            enPausa = p.optString("estado") == "pausa",
            fase = p.optString("fase", "Concentración"),
            fin = fin,
            minutos = p.optInt("minutos", 25),
            asignatura = p.optString("asignatura").takeIf { it.isNotEmpty() && it != "null" },
        )
    }

    /** ¿Está ahora en una clase o en el recreo? (Para que avance la barra del widget de clases.) */
    fun enClaseORecreo(context: Context): Boolean {
        val dia = horarioParaMostrar(context) ?: return false
        if (!dia.esHoy) return false
        val m = minutoAhora()
        return dia.clases.any { m >= it.inicio && m < it.fin } || dia.recreos.any { (ini, fin) -> m >= ini && m < fin }
    }

    /**
     * Cuándo hay que volver a dibujar los widgets: cambio de clase, fin del Pomodoro, amanecer/anochecer o
     * medianoche. Con [cadaPocosMinutos] (hay un widget de clases puesto y estás en clase), también cada 3 minutos.
     */
    fun proximaFrontera(context: Context, cadaPocosMinutos: Boolean = false): Long {
        val ahora = LocalDateTime.now()
        val hoy = ahora.toLocalDate()
        val m = ahora.hour * 60 + ahora.minute
        val candidatos = mutableListOf<Int>()
        diaDeHoy(context)?.optJSONArray("tramos")?.let { tramos ->
            for (i in 0 until tramos.length()) candidatos += tramos.getJSONObject(i).getInt("hasta")
        }
        if (cadaPocosMinutos) candidatos += m + 3
        val (dia, noche) = IconoApp.horasCambioTema(context)
        candidatos += listOf(dia, noche, 24 * 60)
        val siguiente = candidatos.filter { it > m }.minOrNull() ?: (24 * 60)
        var cuando = hoy.atStartOfDay().plusMinutes(siguiente.toLong()).plusSeconds(5)
            .atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        // El fin del Pomodoro, si llega antes.
        pomodoro(context)?.fin?.let { fin -> if (fin > System.currentTimeMillis() && fin < cuando) cuando = fin + 1000 }
        return cuando
    }
}
