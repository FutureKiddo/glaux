package com.nocheconfy.glaux

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Las reglas del contrato CASA v1 (CasaReglas.kt), sin Android:  android> .\gradlew :app:testDebugUnitTest */
class CasaReglasTest {
    private val clave = "sb_publishable_abcdefghijklmnopqrstuvwxyz012345"
    private val t0 = 1_767_000_000_000L

    private fun ok(codigo: String? = "ABCD2345", casa: String? = "casa-1", srv: String? = null, k: String? = null) =
        CasaReglas.respuesta("ok", codigo, casa, t0 + 600_000, srv, k, 0L)

    // ------------------------------------------------------------ las peticiones

    @Test
    fun lasPeticionesSeGuardanYSeLeen() {
        val m = CasaReglas.conNuevo(CasaReglas.conNuevo(emptyMap(), "a", t0), "b", t0 + 1000)
        assertEquals(mapOf("a" to t0, "b" to t0 + 1000), CasaReglas.leer(CasaReglas.escribir(m)))
        assertEquals(emptyMap<String, Long>(), CasaReglas.leer(null))
        assertEquals(mapOf("x" to 5L), CasaReglas.leer("basura;=3;y=no;x=5"))
    }

    @Test
    fun unaPeticionValeDosMinutosYUnaSolaVez() {
        val m = CasaReglas.conNuevo(emptyMap(), "a", t0)
        val quedan = CasaReglas.gastar(m, "a", t0 + 119_000)
        assertEquals(emptyMap<String, Long>(), quedan)
        assertNull("ya usada", CasaReglas.gastar(quedan!!, "a", t0 + 120_000))
        assertNull("caducada", CasaReglas.gastar(m, "a", t0 + 120_000))
        assertNull("no pedida", CasaReglas.gastar(m, "otra", t0 + 1000))
        assertNull("sin id", CasaReglas.gastar(m, null, t0 + 1000))
        assertNull("del futuro", CasaReglas.gastar(m, "a", t0 - 1))
    }

    @Test
    fun lasPeticionesViejasSeTiran() {
        val m = CasaReglas.conNuevo(CasaReglas.conNuevo(emptyMap(), "vieja", t0), "nueva", t0 + 130_000)
        assertEquals(setOf("nueva"), m.keys)
        var muchas: Map<String, Long> = emptyMap()
        repeat(30) { muchas = CasaReglas.conNuevo(muchas, "p$it", t0 + it) }
        assertEquals(20, muchas.size)
        assertTrue("la última siempre está", "p29" in muchas)
    }

    // ------------------------------------------------------------ el servidor

    @Test
    fun soloServidoresHttpsDeSupabase() {
        assertEquals("https://abcd.supabase.co", CasaReglas.servidor("https://abcd.supabase.co"))
        assertEquals("https://abcd.supabase.co", CasaReglas.servidor("https://ABCD.supabase.co/"))
        assertEquals("https://abcd.supabase.co", CasaReglas.servidor("https://abcd.supabase.co:443"))
        for (malo in listOf(
            "http://abcd.supabase.co",
            "https://supabase.co",
            "https://.supabase.co",
            "https://abcd.supabase.co.otro.com",
            "https://abcdsupabase.co",
            "https://otro.com/abcd.supabase.co",
            "https://yo@abcd.supabase.co",
            "https://abcd.supabase.co:8443",
            "https://abcd.supabase.co/rest/v1",
            "https://abcd.supabase.co?x=1",
            "https://abcd.supabase.co#x",
            "https://ab_cd.supabase.co",
            "ftp://abcd.supabase.co",
            "abcd.supabase.co",
            "",
            null,
        )) assertNull(malo, CasaReglas.servidor(malo))
    }

    @Test
    fun laClavePublica() {
        assertTrue(CasaReglas.claveValida(clave))
        assertTrue(CasaReglas.claveValida("eyJhbGciOiJIUzI1NiJ9.eyJyb2xlIjoiYW5vbiJ9.abcdefghijk"))
        assertFalse(CasaReglas.claveValida(null))
        assertFalse(CasaReglas.claveValida("corta"))
        assertFalse(CasaReglas.claveValida("con espacios dentro de la clave publica"))
    }

    // ------------------------------------------------------------ la respuesta

    @Test
    fun conOkVaElCodigoYLaCasa() {
        val r = ok(codigo = " abcd2345 ")
        assertEquals("ok", r.estado)
        assertEquals("ABCD2345", r.codigo)
        assertEquals("casa-1", r.casa)
        assertEquals(t0 + 600_000, r.caduca)
        assertNull("sin servidor: el de dentro", r.srv)
        assertNull(r.k)
    }

    @Test
    fun conOkYServidorVanLosDos() {
        val r = ok(srv = "https://abcd.supabase.co/", k = clave)
        assertEquals("https://abcd.supabase.co", r.srv)
        assertEquals(clave, r.k)
        assertEquals("srv y k, juntos o ninguno", CasaReglas.NO, ok(k = clave))
    }

    @Test
    fun siAlgoNoCuadraNoSeHaceCaso() {
        assertEquals(CasaReglas.NO, ok(codigo = null))
        assertEquals(CasaReglas.NO, ok(codigo = "ABCD234"))
        assertEquals(CasaReglas.NO, ok(codigo = "ABCD234O"))
        assertEquals(CasaReglas.NO, ok(casa = " "))
        assertEquals(CasaReglas.NO, ok(srv = "http://abcd.supabase.co", k = clave))
        assertEquals(CasaReglas.NO, ok(srv = "https://otro.com", k = clave))
        assertEquals(CasaReglas.NO, ok(srv = "https://abcd.supabase.co", k = null))
        assertEquals(CasaReglas.NO, CasaReglas.respuesta("raro", null, null, 0L, null, null, 0L))
        assertEquals(CasaReglas.NO, CasaReglas.respuesta(null, null, null, 0L, null, null, 0L))
    }

    @Test
    fun elServidorFalsoSoloEnUnaApkDePruebas() {
        val falso = "http://10.0.2.2:54321"
        assertNull(CasaReglas.servidor(falso))
        assertEquals(falso, CasaReglas.servidor(falso, prueba = falso))
        assertNull(CasaReglas.servidor("http://10.0.2.2:54322", prueba = falso))
        assertNull(CasaReglas.servidor("http://10.0.2.2:54321/rest", prueba = falso))
        assertEquals("https://abcd.supabase.co", CasaReglas.servidor("https://abcd.supabase.co", prueba = falso))
        assertEquals(CasaReglas.NO, CasaReglas.respuesta("ok", "ABCD2345", "casa-1", 0L, falso, clave, 0L))
        assertEquals(falso, CasaReglas.respuesta("ok", "ABCD2345", "casa-1", 0L, falso, clave, 0L, prueba = falso).srv)
        assertEquals("la APK de verdad no lleva ninguno", "", BuildConfig.ECO_PRUEBA)
    }

    @Test
    fun unaRespuestaQueLlegoTardeSoloSiAunVale() {
        val llego = t0
        // con caduca: hasta 30 s antes de que caduque
        assertTrue(CasaReglas.sigueValiendo("ok", llego + 600_000, llego, llego + 60_000))
        assertTrue(CasaReglas.sigueValiendo("ok", llego + 600_000, llego, llego + 569_999))
        assertFalse(CasaReglas.sigueValiendo("ok", llego + 600_000, llego, llego + 570_000))
        // sin caduca (0): 10 minutos desde que llegó, con el mismo margen
        assertTrue(CasaReglas.sigueValiendo("ok", 0L, llego, llego + 569_999))
        assertFalse(CasaReglas.sigueValiendo("ok", 0L, llego, llego + 570_000))
        // solo «ok», y con la hora de llegada bien
        for (e in listOf("sin_casa", "sin_red", "espera", "no", null)) assertFalse("$e", CasaReglas.sigueValiendo(e, llego + 600_000, llego, llego + 1))
        assertFalse(CasaReglas.sigueValiendo("ok", llego + 600_000, 0L, llego + 1))
        assertFalse("llegó «en el futuro»", CasaReglas.sigueValiendo("ok", llego + 600_000, llego + 5_000, llego + 1))
    }

    @Test
    fun losDemasEstados() {
        for (e in listOf("sin_casa", "sin_red", "no")) {
            val r = CasaReglas.respuesta(e, "ABCD2345", "casa-1", 1L, null, null, 0L)
            assertEquals(RespuestaCasa(e), r)
        }
        assertEquals(60_000L, CasaReglas.respuesta("espera", null, null, 0L, null, null, 60_000L).reintentar)
        assertEquals(3_600_000L, CasaReglas.respuesta("espera", null, null, 0L, null, null, 99_999_999L).reintentar)
        assertEquals(0L, CasaReglas.respuesta("espera", null, null, 0L, null, null, -5L).reintentar)
    }

    @Test
    fun laFirmaEnBytes() {
        val b = CasaReglas.bytes(Casa.FIRMA)
        assertEquals(32, b.size)
        assertEquals(0x26.toByte(), b[0])
        assertEquals(0xe8.toByte(), b[31])
    }
}
