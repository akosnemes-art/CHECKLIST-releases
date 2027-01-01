package com.akosnemes.checklistapp

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import java.io.IOException
import java.util.Locale

class AlarmSoundService : Service() {
    companion object {
        const val ACTION_START = "com.akosnemes.checklistapp.START_ALARM"
        const val ACTION_STOP = "com.akosnemes.checklistapp.STOP_ALARM"

        var current: AlarmSoundService? = null
            private set
        var onChange: (() -> Unit)? = null
        var onForegroundAlarm: (() -> Unit)? = null
        private const val CHANNEL_ID = "checklist_reminders"
        private const val NOTIFICATION_ID = 4202
    }

    val alarms = linkedMapOf<String, Long>()

    private var player: MediaPlayer? = null
    private var audioFocusRequest: AudioFocusRequest? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopAlarm()
            return START_NOT_STICKY
        }

        if (intent?.action != ACTION_START) return START_NOT_STICKY
        val alarm = runCatching {
            val id = intent.getStringExtra("id") ?: return@runCatching null
            val original = intent.getLongExtra("original", 0)
            if (!validReminderId(id) || original <= 0L) null else id to original
        }.getOrNull()
        if (alarm == null) {
            if (alarms.isEmpty()) stopSelfResult(startId)
            return START_NOT_STICKY
        }
        alarms[alarm.first] = alarm.second
        current = this
        val strings = alarmLanguageContext()
        createNotificationChannel(strings)
        startForeground(NOTIFICATION_ID, buildNotification(strings))
        onChange?.invoke()
        onForegroundAlarm?.invoke()
        startAlarmSound()
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        current = null
        onChange?.invoke()
        releasePlayer()
        super.onDestroy()
    }

    private fun alarmLanguageContext(): Context {
        val language = ReminderScheduler.languageTag(this)
        return createConfigurationContext(Configuration(resources.configuration).apply {
            setLocale(Locale.forLanguageTag(language))
        })
    }

    private fun createNotificationChannel(strings: Context) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            strings.getString(R.string.alarm_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = strings.getString(R.string.alarm_channel_description)
            setSound(null, null)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(strings: Context): Notification {
        val openIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, AlarmActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, AlarmSoundService::class.java).apply { action = ACTION_STOP },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(resources.getIdentifier("checklist_logo", "mipmap", packageName))
            .setContentTitle(strings.getString(R.string.checklist_reminder))
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(openIntent)
            .setFullScreenIntent(openIntent, true)
            .addAction(0, strings.getString(R.string.stop_alarm), stopIntent)
            .build()
    }

    private fun startAlarmSound() {
        if (player?.isPlaying == true) return
        releasePlayer()
        val tones = listOfNotNull(
            RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_ALARM),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
        ).distinct()
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioFocusRequest = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_EXCLUSIVE)
            .setAudioAttributes(attributes)
            .build()
            .also(audioManager::requestAudioFocus)
        for (tone in tones) {
            val candidate = MediaPlayer()
            try {
                candidate.setAudioAttributes(attributes)
                candidate.setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                candidate.setDataSource(applicationContext, tone)
                candidate.isLooping = true
                candidate.prepare()
                candidate.start()
                player = candidate
                return
            } catch (error: IOException) {
                candidate.release()
            } catch (error: RuntimeException) {
                candidate.release()
            }
        }
        releasePlayer()
    }

    fun stopAlarm() {
        alarms.clear()
        onChange?.invoke()
        releasePlayer()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun releasePlayer() {
        player?.run {
            if (isPlaying) stop()
            release()
        }
        player = null
        audioFocusRequest?.let {
            val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audioManager.abandonAudioFocusRequest(it)
        }
        audioFocusRequest = null
    }
}
