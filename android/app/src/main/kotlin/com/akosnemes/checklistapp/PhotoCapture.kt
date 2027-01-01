package com.akosnemes.checklistapp

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.graphics.SurfaceTexture
import android.hardware.camera2.*
import android.media.ImageReader
import android.os.Handler
import android.os.Looper
import android.view.Surface
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry

/** One bounded, memory-only Camera2 session shared by covers and receipts. */
internal class PhotoCapture(private val activity: Activity, private val engine: FlutterEngine) {
    companion object { const val REQUEST = 4207 }
    private val manager = activity.getSystemService(CameraManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "checklist/photo")
    private var opening: MethodChannel.Result? = null
    private var capturing: MethodChannel.Result? = null
    private var front = false
    private var orientation = 0
    private var generation = 0
    private var texture: TextureRegistry.SurfaceTextureEntry? = null
    private var surface: Surface? = null
    private var reader: ImageReader? = null
    private var session: CameraCaptureSession? = null
    private var device: CameraDevice? = null
    private val timeout = Runnable { close() }

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "open" -> {
                        close()
                        front = call.arguments == true
                        opening = result
                        if (activity.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
                            permissionResult()
                        } else {
                            activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), REQUEST)
                        }
                    }
                    "capture" -> capture(result)
                    "close" -> { close(); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) { close() }
        }
    }

    fun permissionResult() {
        if (opening == null) return
        try {
            if (activity.checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                opening?.error("permission", "Camera permission required.", null)
                opening = null
                return
            }
            val token = generation
            main.postDelayed(timeout, 12000)
            val ids = manager.cameraIdList.associateBy { manager.getCameraCharacteristics(it)[CameraCharacteristics.LENS_FACING] }
            val rear = ids[CameraCharacteristics.LENS_FACING_BACK]
            val selfie = ids[CameraCharacteristics.LENS_FACING_FRONT]
            val id = (if (front) selfie else rear) ?: rear ?: selfie ?: ids.values.first()
            val info = manager.getCameraCharacteristics(id)
            orientation = info[CameraCharacteristics.SENSOR_ORIENTATION] ?: 0
            val sizes = info[CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP]!!
            val jpeg = sizes.getOutputSizes(ImageFormat.JPEG)
                .filter { it.width.toLong() * it.height <= 4000000 }.maxBy { it.width * it.height }
            val ratio = jpeg.width.toDouble() / jpeg.height
            val size = sizes.getOutputSizes(SurfaceTexture::class.java)
                .filter { it.width <= 1920 && it.height <= 1080 }
                .minWith(compareBy({ kotlin.math.abs(it.width.toDouble() / it.height - ratio) },
                    { kotlin.math.abs(it.width - 1280) }))
            val entry = engine.renderer.createSurfaceTexture()
            texture = entry
            entry.surfaceTexture().setDefaultBufferSize(size.width, size.height)
            val preview = Surface(entry.surfaceTexture())
            surface = preview
            val images = ImageReader.newInstance(jpeg.width, jpeg.height, ImageFormat.JPEG, 2)
            reader = images
            images.setOnImageAvailableListener({ source ->
                if (token != generation) return@setOnImageAvailableListener
                try {
                    val bytes = source.acquireLatestImage()?.use { image ->
                        val buffer = image.planes.first().buffer
                        require(buffer.remaining() in 1..12000000)
                        ByteArray(buffer.remaining()).also { buffer.get(it) }
                    } ?: return@setOnImageAvailableListener
                    main.removeCallbacks(timeout)
                    capturing?.success(bytes)
                    capturing = null
                } catch (_: Exception) { close() }
            }, main)
            manager.openCamera(id, object : CameraDevice.StateCallback() {
                override fun onDisconnected(camera: CameraDevice) = onError(camera, 0)
                override fun onError(camera: CameraDevice, error: Int) {
                    camera.close()
                    if (token == generation) close()
                }
                @Suppress("DEPRECATION")
                override fun onOpened(camera: CameraDevice) {
                    if (generation != token) { camera.close(); return }
                    device = camera
                    try {
                        val request = camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                            addTarget(preview)
                            if (info[CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES]?.contains(
                                CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE) == true) {
                                set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE)
                            }
                        }.build()
                        camera.createCaptureSession(listOf(preview, images.surface), object : CameraCaptureSession.StateCallback() {
                            override fun onConfigured(stream: CameraCaptureSession) {
                                if (generation != token) { stream.close(); return }
                                session = stream
                                try {
                                    stream.setRepeatingRequest(request, null, main)
                                    main.removeCallbacks(timeout)
                                    opening?.success(mapOf("texture" to entry.id(), "width" to size.width,
                                        "height" to size.height, "turns" to orientation / 90,
                                        "switch" to (rear != null && selfie != null)))
                                    opening = null
                                } catch (_: Exception) { close() }
                            }
                            override fun onConfigureFailed(stream: CameraCaptureSession) {
                                if (token == generation) close()
                            }
                        }, main)
                    } catch (_: Exception) { close() }
                }
            }, main)
        } catch (_: Exception) { close() }
    }

    private fun capture(reply: MethodChannel.Result) {
        if (capturing != null || session == null) {
            reply.error("camera", "Camera unavailable.", null)
            return
        }
        capturing = reply
        main.postDelayed(timeout, 8000)
        val request = device!!.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply {
            addTarget(reader!!.surface)
            set(CaptureRequest.JPEG_ORIENTATION, orientation)
        }
        session!!.capture(request.build(), null, main)
    }

    fun close() {
        generation++
        main.removeCallbacks(timeout)
        session?.close()
        session = null
        device?.close()
        device = null
        reader?.close()
        reader = null
        surface?.release()
        surface = null
        texture?.release()
        texture = null
        opening?.error("camera", "Camera unavailable.", null)
        opening = null
        capturing?.error("camera", "Capture interrupted.", null)
        capturing = null
    }

    fun dispose() { channel.setMethodCallHandler(null); close() }
}
