package com.keyzavia.keyboard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test
import java.io.File

/**
 * Guards INTAKE §19 in the build: the keyboard never logs, never reads the clipboard and has no
 * way to reach the network. A change that needs one of these must be discussed, not slipped in.
 */
class PrivacyTest {
    private val forbidden = listOf(
        "android.util.Log", "Log.", "println(", "print(", "System.out", "System.err", "printStackTrace",
        "java.net", "javax.net", "okhttp", "Socket", "HttpURLConnection", "URLConnection",
        "ClipboardManager", "CLIPBOARD_SERVICE", "FirebaseAnalytics", "com.google.android.gms",
    )

    @Test
    fun `keyboard code never logs, reads the clipboard or touches the network`() {
        val sources = File("src/main/kotlin").walkTopDown().filter { it.extension == "kt" }.toList()
        assertFalse(sources.isEmpty())
        val findings = sources.flatMap { file ->
            file.readLines().withIndex()
                .filter { (_, line) -> forbidden.any { it in line } }
                .map { (index, line) -> "${file.name}:${index + 1}: ${line.trim()}" }
        }
        assertEquals("Forbidden API in the keyboard", emptyList<String>(), findings)
    }

    @Test
    fun `keyboard manifest asks for no network permission`() {
        val manifest = File("src/main/AndroidManifest.xml").readText()
        assertFalse(manifest.contains("android.permission.INTERNET"))
        assertFalse(manifest.contains("ACCESS_NETWORK_STATE"))
    }

    @Test
    fun `keyboard build pulls no network, ads or analytics library`() {
        val build = File("build.gradle.kts").readLines().filter { "implementation(" in it && !it.trim().startsWith("//") }
        val allowed = listOf("androidx.core:core", "androidx.customview:customview", "junit:junit", "org.json:json", "androidx.test")
        assertEquals(emptyList<String>(), build.filter { line -> allowed.none { it in line } })
    }
}
