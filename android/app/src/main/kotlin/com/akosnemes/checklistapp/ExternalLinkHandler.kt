package com.akosnemes.checklistapp

import android.app.Activity
import android.app.ActivityOptions
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import java.net.URI

internal class ExternalLinkHandler(private val activity: Activity) {
    private var chooser: android.app.AlertDialog? = null

    @Suppress("DEPRECATION")
    private fun browsers(): Map<ComponentName, String> {
        val manager = activity.packageManager
        // Never send the real address to a resolver or an unselected app.
        val probe = browserIntent(Uri.parse("https://checklist.invalid/"))
        return manager.queryIntentActivities(
            probe, PackageManager.MATCH_DEFAULT_ONLY or PackageManager.GET_RESOLVED_FILTER,
        ).mapNotNull { resolved ->
            val info = resolved.activityInfo ?: return@mapNotNull null
            val filter = resolved.filter ?: return@mapNotNull null
            if (!info.exported || !info.enabled || !info.applicationInfo.enabled ||
                filter.countDataAuthorities() != 0 || filter.countDataPaths() != 0 ||
                !filter.hasDataScheme("https") || !filter.hasCategory(Intent.CATEGORY_BROWSABLE)
            ) return@mapNotNull null
            val name = info.loadLabel(manager).toString().filterNot { it.isISOControl() ||
                Character.getType(it) == Character.FORMAT.toInt() }.take(50)
            ComponentName(info.packageName, info.name) to "$name\n${info.packageName}"
        }.distinctBy { it.first.packageName }.toMap()
    }

    fun open(address: String?, reply: io.flutter.plugin.common.MethodChannel.Result) {
        val uri = address?.let(::parseHttps)
        if (uri == null || chooser != null || activity.isFinishing || activity.isDestroyed) {
            reply.success("unavailable")
            return
        }
        try {
            val candidates = browsers().entries.toList()
            if (candidates.isEmpty()) { reply.success("unavailable"); return }
            var outcome = "cancelled"
            val dialog = android.app.AlertDialog.Builder(activity)
                .setTitle(activity.getString(R.string.open_browser, uri.host))
                .setItems(candidates.map { it.value }.toTypedArray()) { _, index ->
                    val recipient = candidates.getOrNull(index)?.key ?: return@setItems
                    outcome = runCatching {
                        if (recipient !in browsers() || activity.isFinishing || chooser?.isShowing != true) "unavailable"
                        else launch(uri, recipient)
                    }.getOrDefault("unavailable")
                }
                .setNegativeButton(android.R.string.cancel, null)
                .create()
            chooser = dialog
            dialog.window?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
            dialog.setOnDismissListener {
                chooser = null
                reply.success(outcome)
            }
            dialog.show()
        } catch (_: RuntimeException) {
            chooser = null
            reply.success("unavailable")
        }
    }

    fun cancel() { chooser?.dismiss() }

    private fun launch(uri: Uri, recipient: ComponentName): String {
        val url = browserIntent(uri)
        url.component = ComponentName(recipient.packageName, recipient.className)
        return try {
            val options = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ActivityOptions.makeBasic().setShareIdentityEnabled(false).toBundle()
            } else null
            activity.startActivity(url, options)
            "opened"
        } catch (_: ActivityNotFoundException) {
            "unavailable"
        } catch (_: SecurityException) {
            "unavailable"
        }
    }

    private fun browserIntent(uri: Uri): Intent =
        Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE)

    private fun parseHttps(input: String): Uri? {
        if (input.length > 8192 || input.any { it.isISOControl() || it == '\\' }) return null
        val parsed = try { URI(input).parseServerAuthority() } catch (_: Exception) { return null }
        if (!"https".equals(parsed.scheme, ignoreCase = true) ||
            parsed.host.isNullOrEmpty() || parsed.rawUserInfo != null
        ) return null
        return Uri.parse(parsed.toASCIIString()).normalizeScheme()
    }
}
