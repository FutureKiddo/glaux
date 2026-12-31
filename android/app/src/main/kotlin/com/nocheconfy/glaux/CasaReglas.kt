package com.nocheconfy.glaux

import java.net.URI

/** Lo que contesta Elysium Móvil a CASA_PEDIR, ya comprobado (Casa.kt). */
data class RespuestaCasa(
    /** ok | sin_casa | sin_red | espera | no */
    val estado: String,
    val codigo: String? = null,
    val casa: String? = null,
    /** Hasta cuándo vale el código (epoch ms). */
    val caduca: Long = 0L,
    /** El servidor de la casa ("https://<proyecto>.supabase.co"), o null para usar el de dentro. */
    val srv: String? = null,
    val k: String? = null,
    /** Con «espera»: dentro de cuántos ms se puede volver a pedir. */
    val reintentar: Long = 0L,
)

/**
 * Las reglas del contrato CASA v1, sin Android de por medio para poder probarlas
 * (android/app/src/test/.../CasaReglasTest.kt).
 */
object CasaReglas {
    /** Una petición vale 2 minutos y una sola vez. */
    const val VIDA = 2 * 60 * 1000L

    /** Lo que vale un código de eco_codigo(), y el margen que se deja para unirse con él. */
    const val VIDA_CODIGO = 10 * 60 * 1000L
    const val MARGEN = 30 * 1000L
    private const val MAX_PEDIDOS = 20
    private const val MAX_ESPERA = 60 * 60 * 1000L

    /** Los códigos de eco_codigo(): 8 de «ABCDEFGHJKLMNPQRSTUVWXYZ23456789». */
    private val CODIGO = Regex("^[A-HJ-NP-Z2-9]{8}$")
    private val HOST = Regex("^[a-z0-9-]+(\\.[a-z0-9-]+)*$")
    private val CLAVE = Regex("^[A-Za-z0-9._-]{20,2048}$")
    private const val SUPABASE = ".supabase.co"

    val NO = RespuestaCasa("no")

    // ------------------------------------------------------------ las peticiones

    /** Las peticiones guardadas («id=ms;id=ms»). Lo que no se entiende se tira. */
    fun leer(texto: String?): Map<String, Long> {
        if (texto.isNullOrBlank()) return emptyMap()
        val m = LinkedHashMap<String, Long>()
        for (parte in texto.split(';')) {
            val i = parte.indexOf('=')
            if (i <= 0) continue
            val ms = parte.substring(i + 1).toLongOrNull() ?: continue
            m[parte.substring(0, i)] = ms
        }
        return m
    }

    fun escribir(pedidos: Map<String, Long>): String =
        pedidos.entries.joinToString(";") { "${it.key}=${it.value}" }

    /** Las vivas, más la nueva [id]. Las de hace más de 2 minutos se tiran. */
    fun conNuevo(pedidos: Map<String, Long>, id: String, ahora: Long): Map<String, Long> {
        val vivas = pedidos.filter { ahora - it.value in 0 until VIDA }.entries.toList().takeLast(MAX_PEDIDOS - 1)
        return LinkedHashMap<String, Long>().apply {
            for ((k, v) in vivas) put(k, v)
            put(id, ahora)
        }
    }

    /**
     * Si [id] se pidió hace menos de 2 minutos y no se ha usado: lo gasta y devuelve las que quedan.
     * Si no, null (la respuesta no se acepta).
     */
    fun gastar(pedidos: Map<String, Long>, id: String?, ahora: Long): Map<String, Long>? {
        if (id.isNullOrBlank()) return null
        val cuando = pedidos[id] ?: return null
        if (ahora - cuando !in 0 until VIDA) return null
        return pedidos - id
    }

    // ------------------------------------------------------------ el servidor

    /**
     * "https://<proyecto>.supabase.co", sin barra al final, si [srv] es un servidor que se acepta:
     * solo https y un host que acabe en .supabase.co, sin usuario, puerto, ruta, consulta ni ancla.
     * Si no, null.
     *
     * [prueba]: el servidor falso de las pruebas en el AVD (BuildConfig.ECO_PRUEBA, solo en una APK
     * compilada con --dart-define=ECO_PRUEBA=http://10.0.2.2:<puerto>). Vale ese y solo ese; en la
     * de verdad va vacío.
     */
    fun servidor(srv: String?, prueba: String = ""): String? {
        if (srv.isNullOrBlank()) return null
        if (prueba.isNotEmpty() && srv.trim() == prueba) return prueba
        val u = try {
            URI(srv.trim())
        } catch (_: Exception) {
            return null
        }
        if (!u.scheme.equals("https", ignoreCase = true)) return null
        if (u.rawUserInfo != null || u.rawQuery != null || u.rawFragment != null) return null
        if (u.port != -1 && u.port != 443) return null
        if (!(u.rawPath.isNullOrEmpty() || u.rawPath == "/")) return null
        val host = u.host?.lowercase() ?: return null
        if (!HOST.matches(host) || !host.endsWith(SUPABASE) || host.length <= SUPABASE.length) return null
        return "https://$host"
    }

    fun claveValida(k: String?): Boolean = k != null && CLAVE.matches(k)

    // ------------------------------------------------------------ la respuesta

    /**
     * La respuesta tal como la va a usar Glaux. Con «ok» tiene que traer un código que parezca de
     * eco_codigo() y la casa; si trae servidor, tiene que valer y traer su clave. Si algo no cuadra,
     * [NO]: el código es de ese servidor y en otro no valdría.
     */
    fun respuesta(
        estado: String?,
        codigo: String?,
        casa: String?,
        caduca: Long,
        srv: String?,
        k: String?,
        reintentar: Long,
        prueba: String = "",
    ): RespuestaCasa = when (estado) {
        "ok" -> {
            val cod = codigo?.trim()?.uppercase()
            val servidor = servidor(srv, prueba)
            when {
                cod == null || !CODIGO.matches(cod) -> NO
                casa.isNullOrBlank() -> NO
                !srv.isNullOrBlank() && (servidor == null || !claveValida(k)) -> NO
                // srv y k van juntos o ninguno (casa-contrato.md §2)
                srv.isNullOrBlank() && !k.isNullOrBlank() -> NO
                else -> RespuestaCasa(
                    estado = "ok",
                    codigo = cod,
                    casa = casa.trim(),
                    caduca = caduca,
                    srv = servidor,
                    k = if (servidor != null) k else null,
                )
            }
        }
        "sin_casa" -> RespuestaCasa("sin_casa")
        "sin_red" -> RespuestaCasa("sin_red")
        "no" -> NO
        "espera" -> RespuestaCasa("espera", reintentar = reintentar.coerceIn(0L, MAX_ESPERA))
        else -> NO
    }

    /**
     * Una respuesta que llegó cuando Glaux ya no la esperaba (pasados los 15 s): solo se usa si es «ok» y
     * al código aún le queda rato ([MARGEN]). Sin [caduca] (0), se cuenta desde que llegó ([llego]).
     */
    fun sigueValiendo(estado: String?, caduca: Long, llego: Long, ahora: Long): Boolean {
        if (estado != "ok") return false
        val hasta = if (caduca > 0) caduca else llego + VIDA_CODIGO
        return llego in 1..ahora && ahora + MARGEN < hasta
    }

    /** Pasa el SHA-256 en hexadecimal a bytes (para hasSigningCertificate). */
    fun bytes(hex: String): ByteArray =
        ByteArray(hex.length / 2) { i -> hex.substring(i * 2, i * 2 + 2).toInt(16).toByte() }
}
