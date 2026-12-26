package com.nocheconfy.glaux

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject

/**
 * La alarma del Pomodoro, como la de un despertador: suena por el volumen de las
 * alarmas aunque el móvil esté en silencio o en vibración. (El sonido de un aviso
 * normal lo calla el modo silencio aunque el aviso sea "de alarma", por eso el
 * sonido lo pone la app y el aviso va callado.)
 *
 * La app programa cada fin de fase (lib/core/avisos.dart → canal "glaux/alarma").
 * A su hora AlarmaReceiver arranca AlarmaService, que saca el aviso a pantalla
 * completa con «Parar», hace sonar el tono de alarma del móvil en bucle y vibra,
 * hasta que la paras o pasan 3 minutos.
 */
object AlarmaPomodoro {
    const val CANAL = "pomodoro_alarma_v2"
    private const val CANAL_VIEJO = "pomodoro_alarma"

    /** El aviso de la alarma sonando (kIdPomodoroAlarmaAhora en avisos.dart). */
    const val ID_AVISO = 41

    /** La de «Probar la alarma»: no se quita al reprogramar el Pomodoro. */
    private const val ID_PRUEBA = 41
    const val DURACION = 3 * 60 * 1000L
    const val PARAR = "com.nocheconfy.glaux.PARAR_ALARMA"
    private const val SONAR = "com.nocheconfy.glaux.SONAR_ALARMA"
    private const val PREFS = "lucero_alarma"

    /** ¿Está sonando ahora? (Mismo proceso que la app.) */
    @Volatile
    var sonando = false
        internal set

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun crearCanal(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java) ?: return
        // El canal de antes tenía sonido: callado no se puede cambiar, se cambia de canal.
        if (nm.getNotificationChannel(CANAL_VIEJO) != null) nm.deleteNotificationChannel(CANAL_VIEJO)
        if (nm.getNotificationChannel(CANAL) != null) return
        nm.createNotificationChannel(
            NotificationChannel(CANAL, "Alarma del Pomodoro", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Suena como un despertador al acabar cada bloque o descanso, hasta que la paras"
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            },
        )
    }

    private fun alarmaDe(context: Context, id: Int, datos: JSONObject?): PendingIntent {
        val intent = Intent(context, AlarmaReceiver::class.java).setAction(SONAR).putExtra("id", id)
        if (datos != null) {
            intent.putExtra("titulo", datos.optString("titulo"))
                .putExtra("texto", datos.optString("texto"))
                .putExtra("destino", datos.optString("destino", "alarma"))
        }
        return PendingIntent.getBroadcast(
            context,
            5000 + id,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
    }

    private fun ponerEnReloj(context: Context, id: Int, datos: JSONObject) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val cuando = datos.getLong("cuando")
        val pendiente = alarmaDe(context, id, datos)
        val exacta = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exacta) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cuando, pendiente)
        }
    }

    fun programar(context: Context, id: Int, cuando: Long, titulo: String, texto: String, destino: String) {
        crearCanal(context)
        val datos = JSONObject()
            .put("cuando", cuando)
            .put("titulo", titulo)
            .put("texto", texto)
            .put("destino", destino)
        prefs(context).edit().putString(id.toString(), datos.toString()).apply()
        ponerEnReloj(context, id, datos)
    }

    /** Quita las del Pomodoro que aún no han sonado (la de prueba se queda). */
    fun cancelarPendientes(context: Context) {
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val p = prefs(context)
        val editar = p.edit()
        for (clave in p.all.keys) {
            val id = clave.toIntOrNull() ?: continue
            if (id == ID_PRUEBA) continue
            am.cancel(alarmaDe(context, id, null))
            editar.remove(clave)
        }
        editar.apply()
    }

    /** Al encender el móvil o actualizar la app: vuelve a poner las que siguen pendientes. */
    fun reprogramar(context: Context) {
        val p = prefs(context)
        val ahora = System.currentTimeMillis()
        for ((clave, valor) in p.all) {
            val id = clave.toIntOrNull() ?: continue
            val datos = runCatching { JSONObject(valor as String) }.getOrNull()
            if (datos == null || datos.optLong("cuando") <= ahora) {
                p.edit().remove(clave).apply()
            } else {
                ponerEnReloj(context, id, datos)
            }
        }
    }

    /** Suena ya (con la app delante, cuando la fase acaba antes de que salte la programada). */
    fun sonar(context: Context, titulo: String, texto: String, destino: String) {
        crearCanal(context)
        val intent = Intent(context, AlarmaService::class.java)
            .putExtra("titulo", titulo)
            .putExtra("texto", texto)
            .putExtra("destino", destino)
        ContextCompat.startForegroundService(context, intent)
    }

    fun parar(context: Context) {
        context.stopService(Intent(context, AlarmaService::class.java))
    }

    internal fun alRecibir(context: Context, intent: Intent) {
        when (intent.action) {
            PARAR -> parar(context)
            SONAR -> {
                prefs(context).edit().remove(intent.getIntExtra("id", 0).toString()).apply()
                sonar(
                    context,
                    intent.getStringExtra("titulo") ?: "Se acabó el tiempo",
                    intent.getStringExtra("texto") ?: "",
                    intent.getStringExtra("destino") ?: "alarma",
                )
            }
        }
    }

    /** El aviso: a pantalla completa con el móvil bloqueado, con «Parar». */
    internal fun aviso(context: Context, titulo: String, texto: String, destino: String): android.app.Notification {
        // Igual que un aviso de flutter_local_notifications: la app lo recibe como si
        // hubieras tocado su aviso (abre la pantalla de la alarma).
        val abrir = Intent(context, MainActivity::class.java).apply {
            action = "SELECT_NOTIFICATION"
            putExtra("payload", destino)
            putExtra("notificationId", ID_AVISO)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val alAbrir = PendingIntent.getActivity(
            context,
            ID_AVISO,
            abrir,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val alParar = PendingIntent.getBroadcast(
            context,
            ID_AVISO,
            Intent(context, AlarmaReceiver::class.java).setAction(PARAR),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return NotificationCompat.Builder(context, CANAL)
            .setSmallIcon(R.drawable.ic_notificacion)
            .setColor(0xFFD6F27C.toInt())
            .setContentTitle(titulo)
            .setContentText(texto)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setContentIntent(alAbrir)
            .setFullScreenIntent(alAbrir, true)
            // Quitarlo deslizando también la calla.
            .setDeleteIntent(alParar)
            .addAction(0, "Parar", alParar)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .build()
    }
}

class AlarmaReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AlarmaPomodoro.alRecibir(context, intent)
    }
}

/** Mientras suena: el tono de alarma en bucle, la vibración y el aviso. */
class AlarmaService : Service() {
    private var reproductor: MediaPlayer? = null
    private var pitidos: ToneGenerator? = null
    private var vibrador: Vibrator? = null
    private var despierto: PowerManager.WakeLock? = null
    private var foco: AudioFocusRequest? = null
    private val reloj = Handler(Looper.getMainLooper())
    private val pitar = object : Runnable {
        override fun run() {
            pitidos?.startTone(ToneGenerator.TONE_CDMA_ALERT_CALL_GUARD, 600)
            reloj.postDelayed(this, 1200)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val aviso = AlarmaPomodoro.aviso(
            this,
            intent?.getStringExtra("titulo") ?: "Se acabó el tiempo",
            intent?.getStringExtra("texto") ?: "",
            intent?.getStringExtra("destino") ?: "alarma",
        )
        if (!enPrimerPlano(aviso)) {
            // Android no deja: al menos el aviso (callado) y la app suena al abrirla.
            getSystemService(NotificationManager::class.java)?.notify(AlarmaPomodoro.ID_AVISO, aviso)
            stopSelf()
            return START_NOT_STICKY
        }
        if (!AlarmaPomodoro.sonando) {
            AlarmaPomodoro.sonando = true
            despierto = getSystemService(PowerManager::class.java)
                ?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "glaux:alarma")
                ?.apply { acquire(AlarmaPomodoro.DURACION + 5000) }
            sonar()
            vibrar()
            // Si nadie la para, se calla sola (como la pantalla de la alarma).
            reloj.postDelayed({ stopSelf() }, AlarmaPomodoro.DURACION)
        }
        return START_NOT_STICKY
    }

    private fun enPrimerPlano(aviso: android.app.Notification): Boolean {
        val tipos = buildList {
            // Apps con alarmas exactas que siguen sonando en segundo plano (Android 14+).
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                add(ServiceInfo.FOREGROUND_SERVICE_TYPE_SYSTEM_EXEMPTED)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) add(ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        }
        if (tipos.isEmpty()) {
            return runCatching { startForeground(AlarmaPomodoro.ID_AVISO, aviso) }.isSuccess
        }
        for (tipo in tipos) {
            if (runCatching { startForeground(AlarmaPomodoro.ID_AVISO, aviso, tipo) }.isSuccess) return true
        }
        return false
    }

    private val atributos = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private fun sonar() {
        val audio = getSystemService(AudioManager::class.java)
        // La música se pausa mientras suena.
        foco = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(atributos)
            .build()
            .also { audio?.requestAudioFocus(it) }
        val tonos = listOfNotNull(
            RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_ALARM),
            android.provider.Settings.System.DEFAULT_ALARM_ALERT_URI,
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
        )
        for (tono in tonos) {
            reproductor = reproducir(tono) ?: continue
            return
        }
        // Sin ningún tono (p. ej. "Ninguno"): pitidos por el volumen de las alarmas.
        pitidos = runCatching { ToneGenerator(AudioManager.STREAM_ALARM, 100) }.getOrNull()
        reloj.post(pitar)
    }

    private fun reproducir(tono: Uri): MediaPlayer? {
        val r = MediaPlayer()
        return runCatching {
            r.setAudioAttributes(atributos)
            r.setDataSource(this, tono)
            r.isLooping = true
            r.prepare()
            r.start()
            r
        }.onFailure { r.release() }.getOrNull()
    }

    private fun vibrar() {
        val v = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Vibrator::class.java)
        }
        if (v == null || !v.hasVibrator()) return
        vibrador = v
        val efecto = VibrationEffect.createWaveform(longArrayOf(0, 700, 500, 700, 500, 700, 1500), 0)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            v.vibrate(efecto, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_ALARM))
        } else {
            @Suppress("DEPRECATION")
            v.vibrate(efecto, atributos)
        }
    }

    override fun onDestroy() {
        AlarmaPomodoro.sonando = false
        reloj.removeCallbacksAndMessages(null)
        reproductor?.run {
            runCatching { stop() }
            release()
        }
        reproductor = null
        pitidos?.release()
        pitidos = null
        vibrador?.cancel()
        foco?.let { getSystemService(AudioManager::class.java)?.abandonAudioFocusRequest(it) }
        despierto?.takeIf { it.isHeld }?.release()
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
