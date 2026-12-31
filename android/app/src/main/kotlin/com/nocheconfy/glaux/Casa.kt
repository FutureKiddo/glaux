package com.nocheconfy.glaux

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.UUID

/**
 * Entrar en la casa del ecosistema con Elysium Móvil, sin escribir el código de 8 letras
 * (contrato CASA v1, casa-contrato.md en la carpeta de coordinación). Canal "glaux/casa"
 * (lib/features/ecosistema/casa_elysium.dart).
 *
 * 1. [pedir]: si Elysium Móvil está instalado con su firma de publicación, le manda CASA_PEDIR con
 *    un id nuevo.
 * 2. [ReceptorCasa] recibe CASA_CODIGO. Solo la acepta de Elysium Móvil (por el creador de «quien»,
 *    que no se puede falsear) y con un id pedido hace menos de 2 minutos y sin usar. La guarda, y la
 *    parte Dart la recoge con «respuesta».
 * 3. CASA_LISTA (Elysium Móvil acaba de entrar en una casa) no trae datos: se apunta y, con la app
 *    abierta, se avisa al momento. Uno falso no hace nada, porque Glaux vuelve a pedir el código.
 * 4. Si la respuesta llega cuando Glaux ya no espera (Elysium Móvil tardó más de 15 s), se queda
 *    guardada y se avisa («llegada»): Glaux la recoge con «guardada» mientras el código aún valga.
 */
object Casa {
    const val PAQUETE = "com.nocheconfy.elysium"
    const val PEDIR = "com.nocheconfy.elysium.CASA_PEDIR"
    const val CODIGO = "com.nocheconfy.elysium.CASA_CODIGO"
    const val LISTA = "com.nocheconfy.elysium.CASA_LISTA"
    const val ENLAZAR = "com.nocheconfy.elysium.ENLAZAR"

    /** El tipo con el que entra Glaux en la casa. */
    const val TIPO = "glaux"

    /**
     * La firma de publicación de Elysium Móvil (SHA-256 del certificado, la clave nueva con V3).
     * Solo esta: la de depuración, que va en su linaje, no se pone.
     */
    const val FIRMA = "261d66a0f91c42ab4a65899618c1923639783600f53f5fe67ce504714a84a8e8"

    private const val PREFS = "glaux_casa"
    private const val PEDIDOS = "pedidos"
    private const val RESPUESTA = "respuesta"
    private const val AVISO = "aviso"

    /** El canal mientras la app está abierta, para avisar de CASA_LISTA al momento. */
    private var canal: MethodChannel? = null

    fun registrar(activity: Activity, mensajero: BinaryMessenger) {
        val c = MethodChannel(mensajero, "glaux/casa")
        canal = c
        c.setMethodCallHandler { llamada, resultado ->
            val ctx = activity.applicationContext
            when (llamada.method) {
                "listo" -> resultado.success(elysiumListo(ctx))
                "pedir" -> resultado.success(pedir(ctx))
                "respuesta" -> resultado.success(respuesta(ctx, llamada.argument<String>("id")))
                "guardada" -> resultado.success(guardada(ctx))
                "aviso" -> resultado.success(gastarAviso(ctx))
                "enlazar" -> resultado.success(enlazar(activity))
                else -> resultado.notImplemented()
            }
        }
    }

    /** Al cerrar la app (MainActivity.cleanUpFlutterEngine). */
    fun soltar() {
        canal?.setMethodCallHandler(null)
        canal = null
    }

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /**
     * ¿Está Elysium Móvil instalado, con su firma de publicación? Se mira cada vez (se puede
     * instalar o quitar con Glaux abierta). Elysium Móvil necesita Android 10: antes, no está.
     */
    fun elysiumListo(ctx: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return false
        val pm = ctx.packageManager
        return try {
            pm.getPackageInfo(PAQUETE, 0)
            pm.hasSigningCertificate(PAQUETE, CasaReglas.bytes(FIRMA), PackageManager.CERT_INPUT_SHA256)
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    /** Le pide un código a Elysium Móvil. Devuelve el id de la petición, o null si no está. */
    fun pedir(ctx: Context): String? {
        if (!elysiumListo(ctx)) return null
        val id = UUID.randomUUID().toString()
        val p = prefs(ctx)
        val pedidos = CasaReglas.conNuevo(CasaReglas.leer(p.getString(PEDIDOS, null)), id, System.currentTimeMillis())
        p.edit().putString(PEDIDOS, CasaReglas.escribir(pedidos)).apply()
        ctx.sendBroadcast(
            Intent(PEDIR)
                .setPackage(PAQUETE)
                .addFlags(Intent.FLAG_INCLUDE_STOPPED_PACKAGES)
                .putExtra("version", 1)
                .putExtra("quien", Elysium.quien(ctx))
                .putExtra("id", id)
                .putExtra("tipo", TIPO),
        )
        return id
    }

    /** Lo que ha contestado Elysium Móvil a la petición [id], o null si aún nada. Se da una sola vez. */
    fun respuesta(ctx: Context, id: String?): Map<String, Any?>? {
        if (id.isNullOrBlank()) return null
        val p = prefs(ctx)
        val j = runCatching { JSONObject(p.getString(RESPUESTA, null) ?: return null) }.getOrNull() ?: return null
        if (j.optString("id") != id) return null
        p.edit().remove(RESPUESTA).apply()
        return mapa(j)
    }

    /**
     * La respuesta que llegó tarde, si es «ok» y el código aún vale (CasaReglas.sigueValiendo). Se da una
     * sola vez; si ya no vale, se tira.
     */
    fun guardada(ctx: Context): Map<String, Any?>? {
        val p = prefs(ctx)
        val texto = p.getString(RESPUESTA, null) ?: return null
        p.edit().remove(RESPUESTA).apply()
        val j = runCatching { JSONObject(texto) }.getOrNull() ?: return null
        val vale = CasaReglas.sigueValiendo(j.optString("estado"), j.optLong("caduca", 0L), j.optLong("llego", 0L), System.currentTimeMillis())
        return if (vale) mapa(j) else null
    }

    private fun mapa(j: JSONObject): Map<String, Any?> =
        mapOf(
            "estado" to j.optString("estado", "no"),
            "codigo" to j.optString("codigo").ifEmpty { null },
            "casa" to j.optString("casa").ifEmpty { null },
            "caduca" to j.optLong("caduca", 0L),
            "srv" to j.optString("srv").ifEmpty { null },
            "k" to j.optString("k").ifEmpty { null },
            "reintentar" to j.optLong("reintentar", 0L),
        )

    /** CASA_CODIGO: solo de Elysium Móvil y solo con un id que pidió Glaux hace menos de 2 minutos. */
    fun recibirCodigo(ctx: Context, intent: Intent) {
        if (!Elysium.deElysium(intent)) return
        if (intent.getIntExtra("version", 0) < 1) return
        val id = intent.getStringExtra("id")
        val p = prefs(ctx)
        val quedan = CasaReglas.gastar(CasaReglas.leer(p.getString(PEDIDOS, null)), id, System.currentTimeMillis()) ?: return
        val r = CasaReglas.respuesta(
            estado = intent.getStringExtra("estado"),
            codigo = intent.getStringExtra("codigo"),
            casa = intent.getStringExtra("casa"),
            caduca = intent.getLongExtra("caduca", 0L),
            srv = intent.getStringExtra("srv"),
            k = intent.getStringExtra("k"),
            reintentar = intent.getLongExtra("reintentar", 0L),
            prueba = BuildConfig.ECO_PRUEBA,
        )
        val j = JSONObject()
            .put("id", id)
            .put("llego", System.currentTimeMillis())
            .put("estado", r.estado)
            .put("caduca", r.caduca)
            .put("reintentar", r.reintentar)
        r.codigo?.let { j.put("codigo", it) }
        r.casa?.let { j.put("casa", it) }
        r.srv?.let { j.put("srv", it) }
        r.k?.let { j.put("k", it) }
        p.edit().putString(PEDIDOS, CasaReglas.escribir(quedan)).putString(RESPUESTA, j.toString()).apply()
        // Si Glaux ya no la espera (pasaron los 15 s), que la recoja con «guardada».
        canal?.invokeMethod("llegada", null)
    }

    /** CASA_LISTA: sin datos. Se apunta para la próxima vez que se abra Glaux, o se avisa ya. */
    fun recibirLista(ctx: Context) {
        prefs(ctx).edit().putBoolean(AVISO, true).apply()
        canal?.invokeMethod("lista", null)
    }

    /** ¿Ha llegado un CASA_LISTA? Se gasta al mirarlo. */
    fun gastarAviso(ctx: Context): Boolean {
        val p = prefs(ctx)
        val hay = p.getBoolean(AVISO, false)
        if (hay) p.edit().remove(AVISO).apply()
        return hay
    }

    /**
     * Abre «Enlaza tu PC» en Elysium Móvil: "enlazar". Un Elysium Móvil sin ENLAZAR se abre sin más:
     * "abrir". Si no está: "falta".
     */
    fun enlazar(activity: Activity): String {
        if (!elysiumListo(activity)) return "falta"
        val pm = activity.packageManager
        val i = Intent(ENLAZAR)
            .setPackage(PAQUETE)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        return try {
            if (i.resolveActivity(pm) != null) {
                activity.startActivity(i)
                "enlazar"
            } else {
                val lanzar = pm.getLaunchIntentForPackage(PAQUETE) ?: return "falta"
                activity.startActivity(lanzar)
                "abrir"
            }
        } catch (_: Exception) {
            "falta"
        }
    }
}

/** CASA_CODIGO y CASA_LISTA de Elysium Móvil (Casa.kt hace las comprobaciones). */
class ReceptorCasa : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        when (intent.action) {
            Casa.CODIGO -> Casa.recibirCodigo(ctx, intent)
            Casa.LISTA -> Casa.recibirLista(ctx)
        }
    }
}
