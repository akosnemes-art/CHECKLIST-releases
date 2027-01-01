package com.akosnemes.checklistapp

import java.io.File
import java.io.InputStream
import java.io.IOException
import java.io.OutputStream
import java.nio.file.FileVisitResult
import java.nio.file.Files
import java.nio.file.Path
import java.nio.file.SimpleFileVisitor
import java.nio.file.attribute.BasicFileAttributes

private val legacyPhotoInputName = Regex("ocr--?[0-9]+\\.image")

internal fun removeLegacyPhotoInputs(cache: File) {
    cache.listFiles { _, name -> legacyPhotoInputName.matches(name) }?.forEach { it.delete() }
}

internal fun removeLegacyDocumentCopies(cache: File) {
    val root = cache.toPath().resolve("file_picker")
    try {
        // The default file-tree walk deletes links themselves without following them.
        Files.walkFileTree(root, object : SimpleFileVisitor<Path>() {
            override fun visitFile(file: Path, attributes: BasicFileAttributes): FileVisitResult {
                Files.delete(file)
                return FileVisitResult.CONTINUE
            }

            override fun postVisitDirectory(dir: Path, error: IOException?): FileVisitResult {
                if (error != null) throw error
                Files.delete(dir)
                return FileVisitResult.CONTINUE
            }
        })
    } catch (_: IOException) {
        // A missing or busy cache is safe to retry on the next launch.
    }
}

internal class InputSizeLimitException : IllegalArgumentException("The selected file is too large.")

internal fun copyBoundedInput(input: InputStream, output: OutputStream, limit: Int) {
    val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
    var size = 0
    while (true) {
        val count = input.read(buffer)
        if (count == -1) return
        if (count > limit - size) throw InputSizeLimitException()
        output.write(buffer, 0, count)
        size += count
    }
}
