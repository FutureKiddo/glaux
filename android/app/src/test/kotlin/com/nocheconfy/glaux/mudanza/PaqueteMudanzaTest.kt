package com.nocheconfy.glaux.mudanza

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.file.Files
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlin.random.Random

/** El paquete de la mudanza (PaqueteMudanza.kt), sin Android:  android> .\gradlew :app:testDebugUnitTest */
class PaqueteMudanzaTest {
    private lateinit var tmp: File
    private lateinit var vieja: File
    private lateinit var nueva: File

    @Before
    fun preparar() {
        tmp = Files.createTempDirectory("mudanza").toFile()
        vieja = File(tmp, "vieja").apply { mkdirs() }
        nueva = File(tmp, "nueva").apply { mkdirs() }
    }

    @After
    fun limpiar() {
        tmp.deleteRecursively()
    }

    private fun poner(raiz: File, ruta: String, contenido: ByteArray) =
        File(raiz, ruta).apply { parentFile!!.mkdirs(); writeBytes(contenido) }

    private fun poner(raiz: File, ruta: String, texto: String) = poner(raiz, ruta, texto.toByteArray())

    private fun paqueteDe(raiz: File): ByteArray = ByteArrayOutputStream().also { PaqueteMudanza.escribir(raiz, it) }.toByteArray()

    /** Lo que tendría una Glaux de antes: la base, los ajustes, apuntes, el modelo de la IA y cosas que no se llevan. */
    private fun glauxDeAntes() {
        poner(vieja, "app_flutter/lucero.sqlite", Random(1).nextBytes(300_000))
        poner(vieja, "app_flutter/lucero.sqlite-wal", Random(2).nextBytes(4_000))
        poner(vieja, "app_flutter/apuntes/Física/tema 4.pdf", Random(3).nextBytes(120_000))
        poner(vieja, "shared_prefs/FlutterSharedPreferences.xml", "<map><string name=\"flutter.perfil.nombre\">Lucía</string></map>")
        poner(vieja, "shared_prefs/LuceroWidgets.xml", "<map/>")
        poner(vieja, "shared_prefs/glaux_puente.xml", "<map><boolean name=\"mudado\" value=\"true\"/></map>")
        poner(vieja, "files/copias/glaux-copia-auto-2026-12-24.json", "{}")
        poner(vieja, "files/ia/qwen3-0.6b.litertlm", Random(4).nextBytes(50_000))
        poner(vieja, "app_flutter/flutter_assets/AssetManifest.bin", "x")
        poner(vieja, "cache/miniatura.png", "x")
        poner(vieja, "code_cache/algo", "x")
    }

    @Test
    fun loQueSeLlevaYLoQueNo() {
        glauxDeAntes()
        val rutas = PaqueteMudanza.queSeLleva(vieja).map { it.first }
        assertEquals(
            listOf(
                "app_flutter/apuntes/Física/tema 4.pdf",
                "app_flutter/lucero.sqlite",
                "app_flutter/lucero.sqlite-wal",
                "files/copias/glaux-copia-auto-2026-12-24.json",
                "shared_prefs/FlutterSharedPreferences.xml",
                "shared_prefs/LuceroWidgets.xml",
            ),
            rutas,
        )
    }

    @Test
    fun deIdaYVueltaLlegaTodoIgual() {
        glauxDeAntes()
        // La nueva ya tenía su marca de la mudanza y una base vacía de un primer arranque.
        poner(nueva, "shared_prefs/glaux_mudanza.xml", "<map/>")
        poner(nueva, "app_flutter/glaux.sqlite", ByteArray(0))
        poner(nueva, "app_flutter/glaux.sqlite-wal", Random(9).nextBytes(500))

        val espera = File(nueva, "mudanza_espera")
        var ultimo = 0L
        val r = PaqueteMudanza.leer(ByteArrayInputStream(paqueteDe(vieja)), espera) { ultimo = it }
        assertEquals(6, r.archivos)
        assertEquals(r.bytes, ultimo)
        PaqueteMudanza.colocar(espera, nueva)

        assertFalse(espera.exists())
        for ((ruta, original) in PaqueteMudanza.queSeLleva(vieja)) {
            assertTrue("falta $ruta", File(nueva, ruta).readBytes().contentEquals(original.readBytes()))
        }
        // Lo de la nueva que no viene en el paquete se queda; la base vacía y su -wal se van.
        assertTrue(File(nueva, "shared_prefs/glaux_mudanza.xml").exists())
        assertFalse(File(nueva, "app_flutter/glaux.sqlite").exists())
        assertFalse(File(nueva, "app_flutter/glaux.sqlite-wal").exists())
        assertFalse(File(nueva, "files/ia/qwen3-0.6b.litertlm").exists())
        assertFalse(File(nueva, "shared_prefs/glaux_puente.xml").exists())
        assertTrue(PaqueteMudanza.tieneDatos(nueva))
    }

    @Test
    fun unPaqueteCortadoNoSeUsa() {
        glauxDeAntes()
        val entero = paqueteDe(vieja)
        val espera = File(nueva, "mudanza_espera")
        // Cortes dentro de los datos (al final solo está el índice del zip, que leer() no necesita).
        for (corte in listOf(entero.size / 3, entero.size * 2 / 3)) {
            try {
                PaqueteMudanza.leer(ByteArrayInputStream(entero.copyOf(corte)), espera)
                fail("un paquete cortado en $corte no puede valer")
            } catch (e: java.io.IOException) {
                // bien: PaqueteRoto o el zip roto
            }
        }
    }

    @Test
    fun unArchivoEstropeadoSeNota() {
        poner(vieja, "app_flutter/lucero.sqlite", Random(5).nextBytes(200_000)) // al azar: no se comprime
        val bytes = paqueteDe(vieja)
        val inicioDatos = 30 + "app_flutter/lucero.sqlite".length
        bytes[inicioDatos + 5_000] = (bytes[inicioDatos + 5_000] + 1).toByte()
        try {
            PaqueteMudanza.leer(ByteArrayInputStream(bytes), File(nueva, "mudanza_espera"))
            fail("un archivo estropeado no puede pasar")
        } catch (e: java.io.IOException) {
            // bien: el CRC no cuadra (ZipException)
        }
    }

    @Test
    fun sinResumenOConRutasRarasNoVale() {
        fun zip(vararg entradas: Pair<String, String>): ByteArray = ByteArrayOutputStream().also { out ->
            ZipOutputStream(out).use { z ->
                for ((ruta, texto) in entradas) {
                    z.putNextEntry(ZipEntry(ruta))
                    z.write(texto.toByteArray())
                    z.closeEntry()
                }
            }
        }.toByteArray()
        val espera = File(nueva, "mudanza_espera")
        val casos = listOf(
            zip("shared_prefs/a.xml" to "x"), // sin resumen
            zip("../../fuera.txt" to "x", PaqueteMudanza.RESUMEN to "1\t../../fuera.txt\n"),
            zip("/data/fuera.txt" to "x", PaqueteMudanza.RESUMEN to "1\t/data/fuera.txt\n"),
            zip("cache/a.txt" to "x", PaqueteMudanza.RESUMEN to "1\tcache/a.txt\n"), // carpeta que no se lleva
            zip("shared_prefs/a.xml" to "x", PaqueteMudanza.RESUMEN to "2\tshared_prefs/a.xml\n"), // tamaño mal
            zip("shared_prefs/a.xml" to "x", PaqueteMudanza.RESUMEN to "1\tshared_prefs/a.xml\n1\tshared_prefs/b.xml\n"), // falta uno
        )
        for ((i, paquete) in casos.withIndex()) {
            try {
                PaqueteMudanza.leer(ByteArrayInputStream(paquete), espera)
                fail("el caso $i no puede valer")
            } catch (e: PaqueteMudanza.PaqueteRoto) {
                // bien
            }
        }
        assertFalse(File(tmp, "fuera.txt").exists())
        // Y uno bien hecho a mano sí vale.
        val bueno = zip("shared_prefs/a.xml" to "x", PaqueteMudanza.RESUMEN to "1\tshared_prefs/a.xml\n")
        assertEquals(1, PaqueteMudanza.leer(ByteArrayInputStream(bueno), espera).archivos)
    }

    @Test
    fun rutasSeguras() {
        assertTrue(PaqueteMudanza.rutaSegura("app_flutter/a b/c.pdf"))
        for (mala in listOf("", "/a", "a/../b", "a//b", "./a", "a\\b", "C:/a", "a/")) {
            assertFalse(mala, PaqueteMudanza.rutaSegura(mala))
        }
    }

    @Test
    fun sinBaseNuevaNoSeBorraLaDeAqui() {
        // Si no llega ninguna base, la de aquí no se toca.
        poner(nueva, "app_flutter/glaux.sqlite", Random(6).nextBytes(1_000))
        val espera = File(tmp, "espera")
        poner(espera, "shared_prefs/a.xml", "x")
        PaqueteMudanza.colocar(espera, nueva)
        assertTrue(File(nueva, "app_flutter/glaux.sqlite").exists())
        assertTrue(File(nueva, "shared_prefs/a.xml").exists())
    }
}
