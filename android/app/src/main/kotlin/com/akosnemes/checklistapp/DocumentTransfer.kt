package com.akosnemes.checklistapp

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Process
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.IOException

internal class DocumentTransfer(
    private val activity: Activity,
    private val scope: CoroutineScope,
    private val launchPicker: (Intent, Int) -> Unit,
) {
    private data class Request(
        val reply: MethodChannel.Result,
        val byteLimit: Int = 0,
        val export: ByteArray? = null,
    )

    private var pending: Request? = null

    fun handle(call: MethodCall, reply: MethodChannel.Result) {
        if (pending != null) {
            reply.error("document_busy", "Another file is already being handled.", null)
            return
        }

        when (call.method) {
            "pick" -> open(call.arguments as? String, reply)
            "saveBackup" -> save(call, reply)
            else -> reply.notImplemented()
        }
    }

    private fun open(input: String?, reply: MethodChannel.Result) {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
        intent.putExtra(Intent.EXTRA_LOCAL_ONLY, true)
        val limit = when (input) {
            "json" -> {
                intent.type = "application/json"
                32 * 1024 * 1024
            }
            "backup" -> {
                intent.type = "*/*"
                32 * 1024 * 1024
            }
            "cover" -> {
                intent.type = "image/*"
                intent.putExtra(Intent.EXTRA_MIME_TYPES, arrayOf(
                    "image/png", "image/jpeg", "image/gif", "image/webp", "image/bmp",
                ))
                40 * 1024 * 1024
            }
            "receipt" -> {
                intent.type = "image/*"
                12_000_000
            }
            else -> {
                reply.error("document_type", "This type of file is unsupported.", null)
                return
            }
        }
        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        launch(intent, Request(reply, byteLimit = limit))
    }

    private fun save(call: MethodCall, reply: MethodChannel.Result) {
        val arguments = call.arguments as? Map<*, *>
        val fileName = arguments?.get("fileName") as? String
        val bytes = arguments?.get("bytes") as? ByteArray
        if (fileName == null || !exportName.matches(fileName) || bytes == null) {
            reply.error("document_type", "This backup could not be exported.", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/octet-stream"
            putExtra(Intent.EXTRA_TITLE, fileName)
            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        launch(intent, Request(reply, export = bytes))
    }

    private fun launch(intent: Intent, request: Request) {
        pending = request
        try {
            launchPicker(intent, REQUEST_CODE)
        } catch (_: RuntimeException) {
            pending = null
            request.reply.error("document_unavailable", "The Android file picker is unavailable.", null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_CODE) return
        val request = pending ?: return
        if (resultCode == Activity.RESULT_CANCELED) {
            pending = null
            request.reply.success(null)
            return
        }
        val uri = data?.data
        val mode = if (request.export == null) {
            Intent.FLAG_GRANT_READ_URI_PERMISSION
        } else {
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        }
        if (resultCode != Activity.RESULT_OK || uri == null || !activity.hasDocumentGrant(uri, mode)) {
            pending = null
            request.reply.error("document_permission", "Android did not grant access to this file.", null)
            return
        }

        scope.launch {
            try {
                val value = withContext(Dispatchers.IO) {
                    if (request.export == null) {
                        val source = activity.contentResolver.openInputStream(uri) ?: throw IOException()
                        source.use {
                            val bytes = ByteArrayOutputStream()
                            copyBoundedInput(it, bytes, request.byteLimit)
                            bytes.toByteArray()
                        }
                    } else {
                        val destination = activity.contentResolver.openOutputStream(uri, "wt") ?: throw IOException()
                        destination.use { it.write(request.export) }
                        true
                    }
                }
                request.reply.success(value)
            } catch (error: CancellationException) {
                throw error
            } catch (_: InputSizeLimitException) {
                request.reply.error("document_too_large", "The selected file is too large.", null)
            } catch (_: Exception) {
                request.reply.error("document_io", "The selected file could not be accessed.", null)
            } finally {
                pending = null
            }
        }
    }

    fun close() {
        pending?.reply?.error("document_closed", "The file transfer was interrupted.", null)
        pending = null
    }

    private companion object {
        const val REQUEST_CODE = 4102
        val exportName = Regex("checklist-(backup|calendar)-[0-9]{4,}-[0-9]{2}-[0-9]{2}\\.checklist")
    }
}

internal fun Context.hasDocumentGrant(uri: Uri, mode: Int): Boolean =
    uri.scheme == "content" && !uri.authority.isNullOrEmpty() &&
        checkUriPermission(uri, Process.myPid(), Process.myUid(), mode) == PackageManager.PERMISSION_GRANTED
