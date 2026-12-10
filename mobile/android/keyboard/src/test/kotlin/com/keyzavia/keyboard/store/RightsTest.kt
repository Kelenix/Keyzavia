package com.keyzavia.keyboard.store

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.util.Base64

class RightsTest {
    private val keys = keyPair()
    private val publicKey = Base64.getEncoder().encodeToString(keys.public.encoded)
    private val now = 1_800_000_000L

    private fun keyPair(): KeyPair =
        KeyPairGenerator.getInstance("EC").apply { initialize(ECGenParameterSpec("secp256r1")) }.generateKeyPair()

    /** A token as the server signs it: the signature as r and s side by side. */
    private fun token(rights: JSONArray, signer: KeyPair = keys, alg: String = "ES256", exp: Long = now + 86_400): String {
        val url = Base64.getUrlEncoder().withoutPadding()
        val header = url.encodeToString("""{"alg":"$alg","kid":"rights-1"}""".toByteArray())
        val payload = url.encodeToString(
            JSONObject().put("v", 1).put("iat", now - 60).put("exp", exp).put("rights", rights).toString().toByteArray(),
        )
        val der = Signature.getInstance("SHA256withECDSA").run {
            initSign(signer.private)
            update("$header.$payload".toByteArray())
            sign()
        }
        return "$header.$payload.${url.encodeToString(rawOf(der))}"
    }

    private fun rawOf(der: ByteArray): ByteArray {
        val rLength = der[3].toInt()
        val r = der.copyOfRange(4, 4 + rLength)
        val s = der.copyOfRange(6 + rLength, der.size)
        fun fixed(part: ByteArray) = ByteArray(32).also { part.takeLast(32).toByteArray().copyInto(it, 32 - minOf(32, part.size)) }
        return fixed(r) + fixed(s)
    }

    private fun right(scope: String, kind: String? = null, slug: String? = null, until: Long? = null) =
        JSONObject().put("scope", scope).put("source", "purchase")
            .put("kind", kind ?: JSONObject.NULL).put("slug", slug ?: JSONObject.NULL).put("until", until ?: JSONObject.NULL)

    private val bought = JSONArray().put(right("content", "theme", "kente-royal"))

    @Test
    fun `a signed right unlocks its theme only`() {
        val rights = Rights.verify(token(bought), publicKey)!!
        assertTrue(rights.allows("theme", "kente-royal", "purchase", now))
        assertFalse(rights.allows("theme", "other", "purchase", now))
        assertFalse(rights.allows("sticker_pack", "kente-royal", "purchase", now))
    }

    @Test
    fun `a forged or foreign token unlocks nothing`() {
        val valid = token(bought)
        val (header, _, signature) = valid.split('.')
        val forged = Base64.getUrlEncoder().withoutPadding()
            .encodeToString(JSONObject().put("iat", now).put("exp", now + 99).put("rights", bought).toString().toByteArray())
        assertNull(Rights.verify("$header.$forged.$signature", publicKey))
        assertNull(Rights.verify(token(bought, signer = keyPair()), publicKey))
        assertNull(Rights.verify(token(bought, alg = "none"), publicKey))
        assertNull(Rights.verify("not a token", publicKey))
        assertNull(Rights.verify(valid, ""))
    }

    @Test
    fun `a rewarded video's day ends, and an old token is no longer trusted`() {
        val reward = JSONArray().put(right("content", "theme", "sunset", until = now + 3_600))
        val rights = Rights.verify(token(reward), publicKey)!!
        assertTrue(rights.allows("theme", "sunset", "premium", now))
        assertFalse(rights.allows("theme", "sunset", "premium", now + 3_600))
        assertFalse(Rights.verify(token(bought, exp = now), publicKey)!!.allows("theme", "kente-royal", "purchase", now))
    }

    @Test
    fun `Keyzavia Plus unlocks premium themes but not the ones sold on their own`() {
        val rights = Rights.verify(token(JSONArray().put(right("plus"))), publicKey)!!
        assertTrue(rights.allows("theme", "any", "premium", now))
        assertFalse(rights.allows("theme", "any", "purchase", now))
    }

    @Test
    fun `a premium sticker pack shows with Keyzavia Plus only`() {
        val premium = StickerPack("glow", emptyMap(), emptyList(), File("glow"), "premium")
        val free = StickerPack("moods", emptyMap(), emptyList(), File("moods"))
        val plus = Rights.verify(token(JSONArray().put(right("plus"))), publicKey)!!
        val none = Rights.verify(token(JSONArray()), publicKey)!!
        assertTrue(premium.allowedBy(plus, now))
        assertFalse(premium.allowedBy(none, now))
        assertFalse(premium.allowedBy(null, now))
        assertTrue(free.allowedBy(null, now))
    }

    @Test
    fun `signatures are converted to DER, leading zeros included`() {
        val raw = ByteArray(64).also { it[0] = 0; it[1] = 0x7F; it[32] = 0x80.toByte() }
        val der = Rights.derOf(raw)
        assertArrayEquals(byteArrayOf(0x30, (der.size - 2).toByte(), 0x02, 31, 0x7F), der.copyOfRange(0, 5))
        assertArrayEquals(byteArrayOf(0x02, 33, 0, 0x80.toByte()), der.copyOfRange(35, 39))
    }

    @Test
    fun `both base64 alphabets are read`() {
        val bytes = byteArrayOf(-5, -1, 0, 62, 63)
        assertArrayEquals(bytes, Rights.decodeBase64(Base64.getEncoder().encodeToString(bytes)))
        assertArrayEquals(bytes, Rights.decodeBase64(Base64.getUrlEncoder().withoutPadding().encodeToString(bytes)))
    }
}
