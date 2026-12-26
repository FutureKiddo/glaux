package com.nocheconfy.glaux.mudanza

import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * El paquete de la mudanza de la Glaux de antes (com.nocheconfy.app_estudios) a la nueva
 * (com.nocheconfy.glaux): un zip con la carpeta de datos de la app y, al final, un resumen con cada
 * archivo y su tamaño. Sin nada de Android, para poder probarlo en el ordenador
 * (src/test/.../PaqueteMudanzaTest.kt).
 *
 * - La vieja lo escribe ([escribir]) desde su ContentProvider (PuenteMudanza.kt).
 * - La nueva lo lee en una carpeta de espera ([leer]): cada archivo trae su CRC (lo comprueba el zip)
 *   y el resumen dice qué tiene que haber. Si no cuadra, no se usa nada.
 * - Luego lo pone en su sitio ([colocar]) y la app se reinicia para leerlo todo de cero.
 */
object PaqueteMudanza {
    /** Las carpetas de la app que se llevan (dentro de su carpeta de datos). */
    val CARPETAS = listOf("app_flutter", "files", "shared_prefs", "databases", "no_backup")

    /** Lo que no se lleva: el modelo de la IA (345 MB, se vuelve a bajar si hace falta), lo de Flutter
     *  que se regenera y los ajustes de la propia mudanza de cada app. */
    private val FUERA = listOf("files/ia/", "app_flutter/flutter_assets/", "files/flutter_assets/")
    private val PREFS_PROPIAS = setOf("shared_prefs/glaux_puente.xml", "shared_prefs/glaux_mudanza.xml")

    /** El último archivo del zip: una línea «tamaño<TAB>ruta» por archivo. */
    const val RESUMEN = "_resumen_mudanza.txt"

    data class Resumen(val archivos: Int, val bytes: Long)

    class PaqueteRoto(motivo: String) : IOException(motivo)

    /** Una ruta del zip que no se sale de la carpeta («a/b.txt», sin «..», sin «/» delante). */
    fun rutaSegura(ruta: String): Boolean =
        ruta.isNotEmpty() && !ruta.startsWith("/") && !ruta.contains('\\') && !ruta.contains(':') &&
            ruta.split('/').none { it.isEmpty() || it == "." || it == ".." }

    /** ¿Se lleva este archivo (ruta relativa a la carpeta de datos, con «/»)? */
    fun seLleva(ruta: String): Boolean {
        if (!rutaSegura(ruta)) return false
        val partes = ruta.split('/')
        if (partes.size < 2 || partes[0] !in CARPETAS) return false
        if (FUERA.any { ruta.startsWith(it) }) return false
        return ruta !in PREFS_PROPIAS
    }

    /** Los archivos de [raiz] que se llevan, con su ruta relativa, en orden. */
    fun queSeLleva(raiz: File): List<Pair<String, File>> {
        val lista = mutableListOf<Pair<String, File>>()
        for (carpeta in CARPETAS) {
            val dir = File(raiz, carpeta)
            if (!dir.isDirectory) continue
            dir.walkTopDown().onEnter { !java.nio.file.Files.isSymbolicLink(it.toPath()) }.filter { it.isFile }.forEach { f ->
                val ruta = f.relativeTo(raiz).invariantSeparatorsPath
                if (seLleva(ruta)) lista += ruta to f
            }
        }
        return lista.sortedBy { it.first }
    }

    /** Escribe el paquete de [raiz] en [salida] (y la cierra). */
    fun escribir(raiz: File, salida: OutputStream): Resumen {
        val archivos = queSeLleva(raiz)
        val lineas = StringBuilder()
        var bytes = 0L
        ZipOutputStream(salida.buffered()).use { zip ->
            for ((ruta, f) in archivos) {
                zip.putNextEntry(ZipEntry(ruta))
                val n = f.inputStream().use { it.copyTo(zip) }
                zip.closeEntry()
                lineas.append(n).append('\t').append(ruta).append('\n')
                bytes += n
            }
            zip.putNextEntry(ZipEntry(RESUMEN))
            zip.write(lineas.toString().toByteArray(Charsets.UTF_8))
            zip.closeEntry()
        }
        return Resumen(archivos.size, bytes)
    }

    /**
     * Lee el paquete de [entrada] dentro de [espera] (la vacía antes) y comprueba que está entero.
     * [alAvanzar] recibe los bytes leídos hasta ahora. Lanza [PaqueteRoto] si algo no cuadra.
     */
    fun leer(entrada: InputStream, espera: File, alAvanzar: (Long) -> Unit = {}): Resumen {
        if (espera.exists()) espera.deleteRecursively()
        espera.mkdirs()
        val escritos = mutableMapOf<String, Long>()
        var resumen: Map<String, Long>? = null
        var total = 0L
        ZipInputStream(entrada.buffered()).use { zip ->
            while (true) {
                val e = zip.nextEntry ?: break
                if (resumen != null) throw PaqueteRoto("hay algo después del resumen")
                if (e.isDirectory) continue
                if (e.name == RESUMEN) {
                    resumen = leerResumen(zip.readBytes().toString(Charsets.UTF_8))
                    continue
                }
                if (!seLleva(e.name)) throw PaqueteRoto("ruta no válida: ${e.name}")
                if (e.name in escritos) throw PaqueteRoto("repetido: ${e.name}")
                val destino = File(espera, e.name)
                destino.parentFile?.mkdirs()
                var n = 0L
                destino.outputStream().use { out ->
                    val buf = ByteArray(64 * 1024)
                    while (true) {
                        val leidos = zip.read(buf) // el zip comprueba el CRC al acabar cada archivo
                        if (leidos < 0) break
                        out.write(buf, 0, leidos)
                        n += leidos
                        total += leidos
                        alAvanzar(total)
                    }
                }
                escritos[e.name] = n
            }
        }
        val esperado = resumen ?: throw PaqueteRoto("el paquete está cortado (no llega el resumen)")
        if (esperado != escritos) {
            val faltan = esperado.keys - escritos.keys
            throw PaqueteRoto(if (faltan.isNotEmpty()) "faltan ${faltan.size} archivos" else "los tamaños no cuadran")
        }
        return Resumen(escritos.size, escritos.values.sum())
    }

    private fun leerResumen(texto: String): Map<String, Long> = texto.lineSequence().filter { it.isNotBlank() }.associate { linea ->
        val tab = linea.indexOf('\t')
        if (tab <= 0) throw PaqueteRoto("resumen mal escrito")
        val n = linea.substring(0, tab).toLongOrNull() ?: throw PaqueteRoto("resumen mal escrito")
        linea.substring(tab + 1) to n
    }

    /**
     * Pone lo de [espera] en [raiz] (encima de lo que haya con el mismo nombre; lo demás se queda)
     * y borra [espera]. Va archivo a archivo con renameTo, que en la misma partición es instantáneo.
     */
    fun colocar(espera: File, raiz: File) {
        limpiarBases(espera, raiz)
        espera.walkTopDown().filter { it.isFile }.forEach { f ->
            val ruta = f.relativeTo(espera).invariantSeparatorsPath
            val destino = File(raiz, ruta)
            destino.parentFile?.mkdirs()
            if (destino.exists() && !destino.delete()) throw IOException("no se puede sustituir $ruta")
            if (!f.renameTo(destino)) {
                f.copyTo(destino, overwrite = true)
                f.delete()
            }
        }
        espera.deleteRecursively()
    }

    private val RESTOS_DE_BASE = listOf("-wal", "-shm", "-journal")
    private fun esDeBase(nombre: String) =
        nombre.endsWith(".sqlite") || nombre.endsWith(".db") || RESTOS_DE_BASE.any { nombre.endsWith(it) }

    /**
     * Si llegan bases de datos a una carpeta (app_flutter, databases), se quitan antes las que hubiera
     * aquí con sus -wal/-shm: un -wal de la base de antes junto a la que llega la estropearía, y una
     * glaux.sqlite vacía de la nueva taparía la lucero.sqlite que llega (mudanza_nombre.dart solo la
     * copia si no hay glaux.sqlite).
     */
    fun limpiarBases(espera: File, raiz: File) {
        for (carpeta in listOf("app_flutter", "databases")) {
            val llegan = File(espera, carpeta).listFiles()?.filter { it.isFile }?.map { it.name } ?: continue
            if (llegan.none { it.endsWith(".sqlite") || it.endsWith(".db") }) continue
            File(raiz, carpeta).listFiles()?.filter { it.isFile && esDeBase(it.name) }?.forEach { it.delete() }
        }
    }

    /** ¿Tiene [raiz] ya datos de Glaux (una base de datos)? Si los tiene, la mudanza avisa de que se sustituyen. */
    fun tieneDatos(raiz: File): Boolean =
        File(raiz, "app_flutter").listFiles()?.any { it.isFile && it.name.endsWith(".sqlite") && it.length() > 0 } == true
}
