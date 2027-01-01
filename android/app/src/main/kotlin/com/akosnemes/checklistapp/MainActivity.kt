package com.akosnemes.checklistapp

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.graphics.Rect
import android.net.Uri
import android.os.Build
import android.view.RoundedCorner
import android.os.Bundle
import android.provider.Settings
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class MainActivity : FlutterActivity(), SensorEventListener {

    private lateinit var sensorManager: SensorManager
    private var accelerometer: Sensor? = null
    private var motionSink: EventChannel.EventSink? = null
    private var activityResumed = false
    private val ioScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private val documents = DocumentTransfer(this, ioScope) { intent, requestCode ->
        startActivityForResult(systemActivity(intent), requestCode)
    }
    private var camera: PhotoCapture? = null
    private val vault by lazy { LocalVault(applicationContext) }
    private val linkHandler = ExternalLinkHandler(this)
    private val biometricUnlock = AndroidBiometricUnlock(this)

    private var widgetMonth: String? = null
    private var widgetChannel: MethodChannel? = null

    private fun acceptWidgetMonth(source: Intent) {
        if (source.component?.className != "$packageName.WidgetCalendarLaunch") return
        val month = source.action?.takeIf { it.length == 7 } ?: return
        widgetMonth = runCatching { java.time.YearMonth.parse(month) }
            .getOrNull()?.takeIf { it.year in 1..9999 }?.toString() ?: return
        widgetChannel?.invokeMethod("open", null)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) acceptWidgetMonth(intent)
        setIntent(checklistLaunchIntent())
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
        ioScope.launch(Dispatchers.IO) {
            removeLegacyPhotoInputs(cacheDir)
            removeLegacyDocumentCopies(cacheDir)
            cacheDir.listFiles { _, name -> name.matches(Regex("CAP[0-9]+\\.jpg")) }
                ?.forEach { it.delete() }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.decorView.addOnLayoutChangeListener { view, _, _, _, _, _, _, _, _ ->
                val exclusionWidth = (40 * resources.displayMetrics.density).toInt()
                val exclusionHeight = (200 * resources.displayMetrics.density).toInt()
                val top = ((view.height - exclusionHeight) / 2).coerceAtLeast(0)
                view.systemGestureExclusionRects = listOf(
                    Rect(0, top, exclusionWidth, (top + exclusionHeight).coerceAtMost(view.height)),
                )
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        acceptWidgetMonth(intent)
        setIntent(checklistLaunchIntent())
        super.onNewIntent(checklistLaunchIntent())
    }

    private fun checklistLaunchIntent(): Intent {
        // This is a launcher-only entry point. Release builds choose their own Flutter options.
        return Intent(Intent.ACTION_MAIN)
            .setComponent(componentName)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        ChecklistPlugins.register(flutterEngine)
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/calendarWidget")
        widgetChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "consume" -> {
                    result.success(widgetMonth)
                    widgetMonth = null
                }
                "refresh" -> {
                    CalendarWidget.refresh(applicationContext)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        val linkChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/link_handlers")
        linkChannel.setMethodCallHandler { call, result ->
            if (call.method == "open") {
                linkHandler.open(call.arguments as? String, result)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/vault")
            .setMethodCallHandler(::handleVaultCall)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/biometrics")
            .setMethodCallHandler { call, result ->
                if (call.method == "authenticate") biometricUnlock.authenticate(result)
                else result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "flutter/processtext")
            .setMethodCallHandler { call, result ->
                if (call.method == "ProcessText.queryTextActions") result.success(emptyMap<String, String>())
                else result.notImplemented()
            }
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/motion")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    motionSink = events
                    updateSensorRegistration()
                }

                override fun onCancel(arguments: Any?) {
                    motionSink = null
                    sensorManager.unregisterListener(this@MainActivity)
                }
            })

        camera = PhotoCapture(this, flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/documents")
            .setMethodCallHandler(documents::handle)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/reminders")
            .setMethodCallHandler(::handleReminderCall)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "checklist/display")
            .setMethodCallHandler { call, result ->
                if (call.method != "roundedCornerRadius") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                    result.success(null)
                } else {
                    val view = window.decorView
                    view.post {
                        val insets = view.rootWindowInsets
                        val radii = listOf(
                            RoundedCorner.POSITION_TOP_LEFT,
                            RoundedCorner.POSITION_TOP_RIGHT,
                            RoundedCorner.POSITION_BOTTOM_LEFT,
                            RoundedCorner.POSITION_BOTTOM_RIGHT,
                        ).mapNotNull { insets?.getRoundedCorner(it)?.radius }
                        result.success(radii.maxOrNull()?.toDouble()?.div(resources.displayMetrics.density))
                    }
                }
            }

    }

    private fun handleVaultCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "directory" -> result.success(vault.directory.absolutePath)
            "seal", "open" -> {
                val args = call.arguments as? Map<*, *>
                val domain = args?.get("domain") as? String
                val bytes = args?.get("bytes") as? ByteArray
                if (domain.isNullOrEmpty() || domain.length > 200 || bytes == null) {
                    result.error("vault_input", "Invalid storage operation.", null)
                    return
                }
                ioScope.launch {
                    try {
                        val output = withContext(Dispatchers.IO) {
                            if (call.method == "seal") vault.seal(domain, bytes) else vault.open(domain, bytes)
                        }
                        result.success(output)
                    } catch (error: CancellationException) {
                        throw error
                    } catch (_: Exception) {
                        result.error("vault_access", "Secure storage is unavailable.", null)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun handleReminderCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "needsFullScreenAccess") {
            result.success(Build.VERSION.SDK_INT >= 34 &&
                getSystemService(android.app.NotificationManager::class.java).areNotificationsEnabled() &&
                !getSystemService(android.app.NotificationManager::class.java).canUseFullScreenIntent())
            return
        }
        if (call.method == "fullScreenSettings" && Build.VERSION.SDK_INT >= 34) {
            try {
                startActivity(systemActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                    Uri.fromParts("package", packageName, null))))
                result.success(null)
            } catch (_: Exception) {
                result.error("settings_unavailable", null, null)
            }
            return
        }
        if (call.method == "setLanguage") {
            if (ReminderScheduler.saveLanguage(this, call.arguments as? String)) result.success(null)
            else result.error("invalid_reminder_language", null, null)
            return
        }
        if (call.method == "requestExactAlarmAccess") {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                    !ReminderScheduler.canSchedule(this)
                ) {
                    startActivity(systemActivity(Intent(
                        Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                        Uri.fromParts("package", packageName, null),
                    )))
                }
                result.success(null)
            } catch (error: Exception) {
                result.error("exact_alarm_settings_unavailable", error.message, null)
            }
            return
        }
        if (call.method != "sync") {
            result.notImplemented()
            return
        }
        try {
            val reminders = (call.arguments as? List<*>)?.mapNotNull { item ->
                val values = item as? Map<*, *> ?: return@mapNotNull null
                val id = values["id"] as? String ?: return@mapNotNull null
                if (!validReminderId(id)) return@mapNotNull null
                val timeMillis = (values["timeMillis"] as? Number)?.toLong()
                    ?: return@mapNotNull null
                ChecklistReminder(id = id, timeMillis = timeMillis)
            } ?: emptyList()
            if (!ReminderScheduler.sync(applicationContext, reminders)) {
                result.error("exact_alarms_denied", null, null)
                return
            }
            requestNotificationPermissionIfNeeded(
                reminders.any { it.timeMillis > System.currentTimeMillis() },
            )
            result.success(null)
        } catch (_: Exception) {
            result.error("reminder_sync_failed", null, null)
        }
    }

    private var requestedAlarmNotifications = false

    private fun requestNotificationPermissionIfNeeded(hasReminders: Boolean) {
        if (!hasReminders || Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (requestedAlarmNotifications) return
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) return
        requestedAlarmNotifications = true
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            4203,
        )
    }

    @Suppress("DEPRECATION")
    private fun systemActivity(intent: Intent): Intent {
        require(intent.action in setOf(Intent.ACTION_OPEN_DOCUMENT, Intent.ACTION_CREATE_DOCUMENT,
            Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM))
        val handler = packageManager.queryIntentActivities(
            intent, PackageManager.MATCH_DEFAULT_ONLY or PackageManager.MATCH_SYSTEM_ONLY,
        ).firstOrNull { it.activityInfo.exported }
            ?: throw ActivityNotFoundException("The Android system activity is unavailable.")
        return intent.setClassName(handler.activityInfo.packageName, handler.activityInfo.name)
    }

    override fun onRequestPermissionsResult(code: Int, names: Array<out String>, results: IntArray) {
        if (code == PhotoCapture.REQUEST) {
            camera?.permissionResult()
            return
        }
        super.onRequestPermissionsResult(code, names, results)
    }

    @Deprecated("Uses the compatible activity-result path required by FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        documents.onActivityResult(requestCode, resultCode, data)
    }

    override fun onResume() {
        super.onResume()
        activityResumed = true
        AlarmSoundService.onForegroundAlarm = {
            if (activityResumed) startActivity(Intent(this, AlarmActivity::class.java))
        }
        if (AlarmSoundService.current?.alarms?.isNotEmpty() == true) {
            AlarmSoundService.onForegroundAlarm?.invoke()
        }
        if (::sensorManager.isInitialized) updateSensorRegistration()
    }

    override fun onPause() {
        AlarmSoundService.onForegroundAlarm = null
        activityResumed = false
        if (::sensorManager.isInitialized) sensorManager.unregisterListener(this)
        super.onPause()
    }

    private fun updateSensorRegistration() {
        val sensor = accelerometer ?: return
        if (motionSink != null && activityResumed) {
            sensorManager.unregisterListener(this)
            sensorManager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (event.sensor.type != Sensor.TYPE_ACCELEROMETER) return
        motionSink?.success(
            listOf(event.values[0].toDouble(), event.values[1].toDouble()),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    override fun onStop() {
        biometricUnlock.cancel()
        linkHandler.cancel()
        camera?.close()
        PrivateClipboard.clear()
        super.onStop()
    }

    override fun onDestroy() {
        biometricUnlock.cancel()
        documents.close()
        camera?.dispose()
        ioScope.cancel()
        super.onDestroy()
    }
}
