package com.akosnemes.checklistapp

import android.app.KeyguardManager
import android.os.Build
import android.os.Bundle
import android.view.WindowManager.LayoutParams
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

// A separate Flutter entry point never puts the workspace above the keyguard.
class AlarmActivity : FlutterActivity() {
    private var overLock = true
    private lateinit var channel: MethodChannel
    private val refresh: () -> Unit = {
        if (AlarmSoundService.current?.alarms.isNullOrEmpty()) finish()
        else channel.invokeMethod("refresh", null)
    }

    override fun getDartEntrypointFunctionName() = "alarmMain"

    override fun onCreate(savedInstanceState: Bundle?) {
        overLock = getSystemService(KeyguardManager::class.java).isKeyguardLocked
        window.addFlags(LayoutParams.FLAG_SECURE or LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(overLock)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(LayoutParams.FLAG_TURN_SCREEN_ON or
                (if (overLock) LayoutParams.FLAG_SHOW_WHEN_LOCKED else 0))
        }
        super.onCreate(savedInstanceState)
        AlarmSoundService.onChange = refresh
        if (AlarmSoundService.current?.alarms.isNullOrEmpty()) finish()
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        // The alarm engine uses only the explicitly installed channels below.
        val messenger = engine.dartExecutor.binaryMessenger
        channel = MethodChannel(messenger, "checklist/ringing")
        channel.setMethodCallHandler { call, result ->
            val service = AlarmSoundService.current
            when (call.method) {
                "active" -> result.success(service?.alarms?.keys?.toList() ?: emptyList<String>())
                "stop" -> {
                    result.success(true)
                    service?.stopAlarm()
                }
                "snooze" -> {
                    val ok = service != null && ReminderScheduler.snooze(
                        this, service.alarms, call.arguments as? Int ?: 0)
                    result.success(ok)
                    if (ok) service.stopAlarm()
                }
                "unlock" -> getSystemService(KeyguardManager::class.java)
                    .requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
                        override fun onDismissSucceeded() {
                            if (!isDestroyed) recreate()
                        }
                    }).also { result.success(null) }
                "locked" -> result.success(overLock)
                else -> result.notImplemented()
            }
        }

        val vault = LocalVault(applicationContext)
        MethodChannel(messenger, "checklist/alarmRecords", io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            val record = call.method
            if (record !in setOf("theme", "language", "themeColours", "privacy", "appProtection") &&
                (overLock || record !in setOf("projects", "calendarEntries"))) {
                result.error("restricted", null, null)
            } else try {
                val key = "checklist.$record.v1"
                val file = File(vault.directory, "records/$key.sealed")
                result.success(if (file.exists()) vault.open("preference:$key", file.readBytes()) else null)
            } catch (_: Exception) {
                result.error("unavailable", null, null)
            }
        }
    }

    override fun onDestroy() {
        if (AlarmSoundService.onChange === refresh) AlarmSoundService.onChange = null
        super.onDestroy()
    }
}
