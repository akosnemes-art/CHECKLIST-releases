package com.akosnemes.checklistapp

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

internal class LocalVault(context: Context) {
    val directory = File(context.noBackupFilesDir, "checklist-vault")

    @Synchronized
    fun seal(domain: String, data: ByteArray): ByteArray {
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key(allowCreate = true))
        require(cipher.iv.size == NONCE_BYTES)
        cipher.updateAAD(domain.toByteArray(Charsets.UTF_8))
        return cipher.iv + cipher.doFinal(data)
    }

    @Synchronized
    fun open(domain: String, data: ByteArray): ByteArray {
        require(data.size >= NONCE_BYTES + TAG_BITS / 8)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(allowCreate = false), GCMParameterSpec(TAG_BITS, data, 0, NONCE_BYTES))
        cipher.updateAAD(domain.toByteArray(Charsets.UTF_8))
        return cipher.doFinal(data, NONCE_BYTES, data.size - NONCE_BYTES)
    }

    private fun key(allowCreate: Boolean): SecretKey {
        val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
        val existing = store.getKey(KEY_ALIAS, null)
        if (existing is SecretKey) return existing
        check(allowCreate && !directory.walkTopDown().any(File::isFile)) { "Vault key unavailable" }
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
        )
            .setKeySize(256)
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true)
            .build()
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER).run {
            init(spec)
            generateKey()
        }
    }

    private companion object {
        const val PROVIDER = "AndroidKeyStore"
        const val KEY_ALIAS = "com.akosnemes.checklistapp.localVault.v1"
        const val NONCE_BYTES = 12
        const val TAG_BITS = 128
    }
}
