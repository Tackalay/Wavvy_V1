package com.example.wavvy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder

class WavvyMediaService : Service() {

    companion object {
        const val CHANNEL_ID = "wavvy_playback_channel"
        const val NOTIFICATION_ID = 1001

        const val ACTION_PREV = "com.example.wavvy.ACTION_PREV"
        const val ACTION_PLAY_PAUSE = "com.example.wavvy.ACTION_PLAY_PAUSE"
        const val ACTION_NEXT = "com.example.wavvy.ACTION_NEXT"

        var onMediaAction: ((String, Long?) -> Unit)? = null

        private var currentTitle: String = "Wavvy Player"
        private var currentArtist: String = "Artista desconocido"
        private var currentAlbum: String = ""
        private var currentIsPlaying: Boolean = false
        private var currentPositionMs: Long = 0L
        private var currentDurationMs: Long = 0L
        private var currentSpeed: Float = 1.0f
        private var currentArtwork: Bitmap? = null

        var instance: WavvyMediaService? = null

        fun updateState(
            context: Context,
            title: String,
            artist: String,
            album: String,
            isPlaying: Boolean,
            positionMs: Long,
            durationMs: Long,
            speed: Float,
            artBytes: ByteArray?
        ) {
            val titleChanged = currentTitle != title || currentArtist != artist
            currentTitle = title
            currentArtist = artist
            currentAlbum = album
            currentIsPlaying = isPlaying
            currentPositionMs = positionMs
            currentDurationMs = durationMs
            currentSpeed = speed

            if (artBytes != null && artBytes.isNotEmpty()) {
                try {
                    currentArtwork = BitmapFactory.decodeByteArray(artBytes, 0, artBytes.size)
                } catch (_: Exception) {
                }
            } else if (titleChanged) {
                currentArtwork = null
            }

            val service = instance
            if (service != null) {
                service.refreshNotificationAndSession()
            } else {
                val intent = Intent(context, WavvyMediaService::class.java)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        context.startForegroundService(intent)
                    } else {
                        context.startService(intent)
                    }
                } catch (_: Exception) {
                }
            }
        }

        fun stopServiceNotification(context: Context) {
            try {
                instance?.stopForeground(STOP_FOREGROUND_REMOVE)
                instance?.stopSelf()
            } catch (_: Exception) {
                context.stopService(Intent(context, WavvyMediaService::class.java))
            }
        }
    }

    private var mediaSession: MediaSession? = null
    private lateinit var notificationManager: NotificationManager

    private val actionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                ACTION_PREV -> onMediaAction?.invoke("previous", null)
                ACTION_PLAY_PAUSE -> onMediaAction?.invoke("togglePlayPause", null)
                ACTION_NEXT -> onMediaAction?.invoke("next", null)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        createNotificationChannel()
        initMediaSession()
        registerActionReceiver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        refreshNotificationAndSession()
        return START_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Reproducción de Música Wavvy",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Controles de reproducción en barra de notificaciones y pantalla de bloqueo"
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun initMediaSession() {
        mediaSession = MediaSession(this, "WavvyMediaSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    onMediaAction?.invoke("play", null)
                }

                override fun onPause() {
                    onMediaAction?.invoke("pause", null)
                }

                override fun onSkipToNext() {
                    onMediaAction?.invoke("next", null)
                }

                override fun onSkipToPrevious() {
                    onMediaAction?.invoke("previous", null)
                }

                override fun onSeekTo(pos: Long) {
                    onMediaAction?.invoke("seek", pos)
                }

                override fun onStop() {
                    onMediaAction?.invoke("pause", null)
                }
            })
            isActive = true
        }
    }

    private fun registerActionReceiver() {
        val filter = IntentFilter().apply {
            addAction(ACTION_PREV)
            addAction(ACTION_PLAY_PAUSE)
            addAction(ACTION_NEXT)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(actionReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(actionReceiver, filter)
        }
    }

    fun refreshNotificationAndSession() {
        val session = mediaSession ?: return

        // 1. Actualizar MediaMetadata (Título, Artista, Álbum, Duración y Carátula para Pantalla de Bloqueo)
        val metadataBuilder = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, currentTitle)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, currentArtist)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, currentAlbum)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, currentDurationMs)

        if (currentArtwork != null) {
            metadataBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, currentArtwork)
            metadataBuilder.putBitmap(MediaMetadata.METADATA_KEY_ART, currentArtwork)
        }
        session.setMetadata(metadataBuilder.build())

        // 2. Actualizar PlaybackState (Estado, posición de barra de progreso y botones habilitados)
        val stateCode = if (currentIsPlaying) {
            PlaybackState.STATE_PLAYING
        } else {
            PlaybackState.STATE_PAUSED
        }

        val playbackState = PlaybackState.Builder()
            .setActions(
                PlaybackState.ACTION_PLAY or
                    PlaybackState.ACTION_PAUSE or
                    PlaybackState.ACTION_PLAY_PAUSE or
                    PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                    PlaybackState.ACTION_SEEK_TO
            )
            .setState(stateCode, currentPositionMs, if (currentIsPlaying) currentSpeed else 0f)
            .build()
        session.setPlaybackState(playbackState)

        // 3. Construir Notificación MediaStyle con controles e imagen de carátula
        val notification = buildNotification(session)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (_: Exception) {
            notificationManager.notify(NOTIFICATION_ID, notification)
        }
    }

    private fun buildNotification(session: MediaSession): Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val prevPending = PendingIntent.getBroadcast(
            this,
            1,
            Intent(ACTION_PREV).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val playPausePending = PendingIntent.getBroadcast(
            this,
            2,
            Intent(ACTION_PLAY_PAUSE).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val nextPending = PendingIntent.getBroadcast(
            this,
            3,
            Intent(ACTION_NEXT).setPackage(packageName),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val prevAction = Notification.Action.Builder(
            Icon.createWithResource(this, android.R.drawable.ic_media_previous),
            "Anterior",
            prevPending
        ).build()

        val playPauseIcon = if (currentIsPlaying) {
            android.R.drawable.ic_media_pause
        } else {
            android.R.drawable.ic_media_play
        }
        val playPauseLabel = if (currentIsPlaying) "Pausar" else "Reproducir"
        val playPauseAction = Notification.Action.Builder(
            Icon.createWithResource(this, playPauseIcon),
            playPauseLabel,
            playPausePending
        ).build()

        val nextAction = Notification.Action.Builder(
            Icon.createWithResource(this, android.R.drawable.ic_media_next),
            "Siguiente",
            nextPending
        ).build()

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val mediaStyle = Notification.MediaStyle()
            .setMediaSession(session.sessionToken)
            .setShowActionsInCompactView(0, 1, 2)

        builder
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentTitle(currentTitle)
            .setContentText(currentArtist)
            .setSubText(currentAlbum)
            .setContentIntent(contentPendingIntent)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(currentIsPlaying)
            .setShowWhen(false)
            .setStyle(mediaStyle)
            .addAction(prevAction)
            .addAction(playPauseAction)
            .addAction(nextAction)

        if (currentArtwork != null) {
            builder.setLargeIcon(currentArtwork)
        }

        return builder.build()
    }

    override fun onDestroy() {
        instance = null
        try {
            unregisterReceiver(actionReceiver)
        } catch (_: Exception) {
        }
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}
