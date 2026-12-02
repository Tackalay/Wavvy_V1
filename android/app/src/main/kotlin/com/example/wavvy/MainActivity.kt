package com.example.wavvy

import android.content.Context
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.wavvy/media_control"
    private var methodChannel: MethodChannel? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    // Efectos de audio nativos de Android (Equalizer, BassBoost, Virtualizer)
    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var currentAudioSessionId: Int = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel = channel

        WavvyMediaService.onMediaAction = { action, posMs ->
            mainHandler.post {
                val args = mutableMapOf<String, Any>("action" to action)
                if (posMs != null) {
                    args["positionMs"] = posMs
                }
                channel.invokeMethod("onMediaAction", args)
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateNotification" -> {
                    val title = call.argument<String>("title") ?: "Wavvy Player"
                    val artist = call.argument<String>("artist") ?: "Artista desconocido"
                    val album = call.argument<String>("album") ?: ""
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: false
                    val positionMs = (call.argument<Number>("positionMs")?.toLong()) ?: 0L
                    val durationMs = (call.argument<Number>("durationMs")?.toLong()) ?: 0L
                    val speed = (call.argument<Number>("speed")?.toFloat()) ?: 1.0f
                    val artBytes = call.argument<ByteArray>("artBytes")

                    WavvyMediaService.updateState(
                        context = applicationContext,
                        title = title,
                        artist = artist,
                        album = album,
                        isPlaying = isPlaying,
                        positionMs = positionMs,
                        durationMs = durationMs,
                        speed = speed,
                        artBytes = artBytes
                    )
                    result.success(true)
                }

                "stopNotification" -> {
                    WavvyMediaService.stopServiceNotification(applicationContext)
                    result.success(true)
                }

                "applyAudioEffects" -> {
                    val sessionId = call.argument<Int>("sessionId") ?: 0
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    val bandGains = call.argument<List<Double>>("bands") ?: listOf(0.0, 0.0, 0.0, 0.0, 0.0)
                    val bassStrength = call.argument<Int>("bassBoost") ?: 0
                    val virtualizerStrength = call.argument<Int>("virtualizer") ?: 0

                    applyAudioEffectsInternal(
                        sessionId = sessionId,
                        enabled = enabled,
                        bandGains = bandGains,
                        bassStrength = bassStrength,
                        virtualizerStrength = virtualizerStrength
                    )
                    result.success(true)
                }

                "savePrefs" -> {
                    val prefs = applicationContext.getSharedPreferences("wavvy_prefs", Context.MODE_PRIVATE)
                    val editor = prefs.edit()
                    val map = call.arguments as? Map<*, *>
                    map?.forEach { (k, v) ->
                        val key = k?.toString() ?: return@forEach
                        when (v) {
                            is Boolean -> editor.putBoolean(key, v)
                            is Int -> editor.putInt(key, v)
                            is Long -> editor.putLong(key, v)
                            is Double -> editor.putFloat(key, v.toFloat())
                            is String -> editor.putString(key, v)
                        }
                    }
                    editor.apply()
                    result.success(true)
                }

                "loadPrefs" -> {
                    val prefs = applicationContext.getSharedPreferences("wavvy_prefs", Context.MODE_PRIVATE)
                    result.success(prefs.all)
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun applyAudioEffectsInternal(
        sessionId: Int,
        enabled: Boolean,
        bandGains: List<Double>,
        bassStrength: Int,
        virtualizerStrength: Int
    ) {
        try {
            val targetSession = if (sessionId > 0) sessionId else 0
            if (equalizer == null || currentAudioSessionId != targetSession) {
                releaseAudioEffects()
                currentAudioSessionId = targetSession
                equalizer = Equalizer(0, targetSession)
                bassBoost = BassBoost(0, targetSession)
                virtualizer = Virtualizer(0, targetSession)
            }

            equalizer?.let { eq ->
                eq.enabled = enabled
                val numBands = eq.numberOfBands.toInt()
                val range = eq.bandLevelRange
                val minLevel = range[0].toInt() // ej. -1500 mB (-15 dB)
                val maxLevel = range[1].toInt() // ej. +1500 mB (+15 dB)

                for (i in 0 until minOf(numBands, bandGains.size)) {
                    // bandGains[i] viene en rango -1.0 a +1.0
                    val normalized = bandGains[i].coerceIn(-1.0, 1.0)
                    val level = if (normalized >= 0) {
                        (normalized * maxLevel).toInt()
                    } else {
                        (-normalized * minLevel).toInt()
                    }
                    eq.setBandLevel(i.toShort(), level.coerceIn(minLevel, maxLevel).toShort())
                }
            }

            bassBoost?.let { bb ->
                bb.enabled = enabled && bassStrength > 0
                if (bb.strengthSupported) {
                    bb.setStrength(bassStrength.coerceIn(0, 1000).toShort())
                }
            }

            virtualizer?.let { virt ->
                virt.enabled = enabled && virtualizerStrength > 0
                if (virt.strengthSupported) {
                    virt.setStrength(virtualizerStrength.coerceIn(0, 1000).toShort())
                }
            }
        } catch (_: Exception) {
            // Algunos dispositivos restringen AudioEffect en sesión 0; ignorar de forma segura
        }
    }

    private fun releaseAudioEffects() {
        try {
            equalizer?.release()
            bassBoost?.release()
            virtualizer?.release()
        } catch (_: Exception) {
        }
        equalizer = null
        bassBoost = null
        virtualizer = null
    }

    override fun onDestroy() {
        releaseAudioEffects()
        super.onDestroy()
    }
}
