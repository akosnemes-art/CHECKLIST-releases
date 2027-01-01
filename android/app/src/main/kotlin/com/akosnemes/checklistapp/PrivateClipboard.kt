package com.akosnemes.checklistapp

import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager

@Suppress("UNUSED_PARAMETER")
internal object PrivateClipboard {
    @Volatile private var clip: ClipData? = null

    fun clear() { clip = null }

    // The unused receiver keeps Flutter's existing invocation stack compatible.
    @JvmStatic fun setPrimaryClip(receiver: ClipboardManager?, value: ClipData) {
        clip = value
    }

    @JvmStatic fun getPrimaryClip(receiver: ClipboardManager?): ClipData? = clip

    @JvmStatic fun hasPrimaryClip(receiver: ClipboardManager?): Boolean = clip != null

    @JvmStatic fun getPrimaryClipDescription(receiver: ClipboardManager?): ClipDescription? =
        clip?.description
}
