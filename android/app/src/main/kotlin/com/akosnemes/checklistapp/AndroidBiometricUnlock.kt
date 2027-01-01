package com.akosnemes.checklistapp

import android.annotation.TargetApi
import android.app.Activity
import android.app.AlertDialog
import android.content.Context
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.hardware.fingerprint.FingerprintManager
import android.os.Build
import android.os.CancellationSignal
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodChannel

internal class AndroidBiometricUnlock(private val activity: Activity) {
    private class Session(val reply: MethodChannel.Result) {
        val signal = CancellationSignal()
        var dialog: AlertDialog? = null
    }

    private var pending: Session? = null

    fun authenticate(reply: MethodChannel.Result) {
        if (pending != null || activity.isFinishing || activity.isDestroyed) {
            reply.success(false)
            return
        }
        val session = Session(reply)
        pending = session
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                SystemPrompt.authenticate(activity, session.signal) { accepted ->
                    finish(session, accepted)
                }
            } else {
                authenticateFingerprint(session)
            }
        } catch (_: RuntimeException) {
            finish(session, false)
        }
    }

    fun cancel() {
        pending?.let { finish(it, false) }
    }

    private fun finish(session: Session, accepted: Boolean) {
        if (pending !== session) return
        pending = null
        session.signal.cancel()
        session.dialog?.dismiss()
        session.reply.success(accepted)
    }

    @Suppress("DEPRECATION")
    private fun authenticateFingerprint(session: Session) {
        val manager = activity.getSystemService(FingerprintManager::class.java)
        if (manager == null || !manager.isHardwareDetected || !manager.hasEnrolledFingerprints()) {
            finish(session, false)
            return
        }
        val dialog = AlertDialog.Builder(activity)
            .setTitle(R.string.biometric_unlock_title)
            .setMessage(R.string.biometric_touch_sensor)
            .setNegativeButton(android.R.string.cancel) { _, _ -> finish(session, false) }
            .setOnCancelListener { finish(session, false) }
            .create()
        session.dialog = dialog
        dialog.setCanceledOnTouchOutside(false)
        dialog.show()
        manager.authenticate(null, session.signal, 0, object : FingerprintManager.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: FingerprintManager.AuthenticationResult) {
                finish(session, true)
            }

            override fun onAuthenticationError(code: Int, message: CharSequence) {
                finish(session, false)
            }
        }, null)
    }

    @TargetApi(Build.VERSION_CODES.P)
    private object SystemPrompt {
        fun authenticate(context: Context, signal: CancellationSignal, complete: (Boolean) -> Unit) {
            val executor = ContextCompat.getMainExecutor(context)
            val builder = BiometricPrompt.Builder(context)
                .setTitle(context.getString(R.string.biometric_unlock_title))
                .setNegativeButton(context.getString(android.R.string.cancel), executor) { _, _ ->
                    complete(false)
                }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_WEAK)
            }
            // This prompt gates the UI. Vault encryption uses the separate AES-GCM key.
            builder.build().authenticate(signal, executor, object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    complete(true)
                }

                override fun onAuthenticationError(code: Int, message: CharSequence) {
                    complete(false)
                }
            })
        }
    }
}
