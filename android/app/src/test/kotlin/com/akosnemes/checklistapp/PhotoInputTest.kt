package com.akosnemes.checklistapp

import java.io.ByteArrayOutputStream
import java.nio.file.Files
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.Rule
import org.junit.rules.TemporaryFolder

class PhotoInputTest {
    @get:Rule val cache = TemporaryFolder()

    @Test fun acceptsExactLimitAndRejectsTheFirstOversizeChunk() {
        val original = ByteArray(8192) { it.toByte() }
        val output = ByteArrayOutputStream()
        copyBoundedInput(original.inputStream(), output, original.size)
        assertArrayEquals(original, output.toByteArray())
        output.reset()
        assertThrows(IllegalArgumentException::class.java) {
            copyBoundedInput((original + 0.toByte()).inputStream(), output, original.size)
        }
        assertEquals(original.size, output.size())
    }

    @Test fun removesOnlyOrphanedInputsFromOlderBuilds() {
        cache.newFile("ocr-123456.image")
        cache.newFile("ocr--98765.image")
        cache.newFile("selected-image-123.image")
        cache.newFile("cover.jpg")
        removeLegacyPhotoInputs(cache.root)
        assertEquals(setOf("selected-image-123.image", "cover.jpg"), cache.root.list()?.toSet())
    }

    @Test fun removesOldDocumentCopiesWithoutFollowingLinks() {
        val old = cache.newFolder("file_picker", "123")
        old.resolve("backup.json").writeText("{}")
        val unrelated = cache.newFolder("unrelated")
        unrelated.resolve("keep.json").writeText("{}")
        Files.createSymbolicLink(old.resolve("link").toPath(), unrelated.toPath())

        removeLegacyDocumentCopies(cache.root)
        removeLegacyDocumentCopies(cache.root)

        assertEquals(setOf("unrelated"), cache.root.list()?.toSet())
        assertEquals(setOf("keep.json"), unrelated.list()?.toSet())
    }
}
