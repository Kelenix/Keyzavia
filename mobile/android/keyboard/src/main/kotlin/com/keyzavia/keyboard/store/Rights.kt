package com.keyzavia.keyboard.store

import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.security.KeyFactory
import java.security.Signature
import java.security.spec.X509EncodedKeySpec

/**
 * The user's rights as the server signed them (ADR-044): a compact JWS (ES256) the app copies to
 * `rights.jwt`. The keyboard checks the signature itself, with the public key the app ships, and
 * never goes online: a file edited on the phone unlocks nothing.
 */
class Rights private constructor(private val items: List<Item>, val issuedAt: Long, val expiresAt: Long) {
    /** Times in seconds since 1970; [until] null for ever. */
    class Item(val scope: String, val kind: String?, val slug: String?, val until: Long?)

    /**
     * Whether an item needing a right may be used at [now]: its own right (a purchase, or a rewarded
     * video until its end), or Keyzavia Plus for a premium one. Nothing once the token is too old.
     */
    fun allows(kind: String, slug: String, access: String, now: Long): Boolean {
        if (now >= expiresAt) return false
        val active = items.filter { it.until == null || it.until > now }
        return active.any { it.scope == "content" && it.kind == kind && it.slug == slug } ||
            (access == "premium" && active.any { it.scope == "plus" })
    }

    companion object {
        /** The rights in [token] when [publicKey] (X.509, base64) signed it, else null. */
        fun verify(token: String, publicKey: String): Rights? = runCatching {
            val parts = token.split('.')
            require(parts.size == 3)
            require(JSONObject(String(decodeBase64(parts[0]))).getString("alg") == "ES256")
            val key = KeyFactory.getInstance("EC").generatePublic(X509EncodedKeySpec(decodeBase64(publicKey)))
            val signature = Signature.getInstance("SHA256withECDSA").apply {
                initVerify(key)
                update("${parts[0]}.${parts[1]}".toByteArray())
            }
            require(signature.verify(derOf(decodeBase64(parts[2]))))
            parse(JSONObject(String(decodeBase64(parts[1]))))
        }.getOrNull()

        private fun parse(payload: JSONObject): Rights {
            val list = payload.getJSONArray("rights")
            val items = (0 until list.length()).map { index ->
                val right = list.getJSONObject(index)
                Item(
                    scope = right.getString("scope"),
                    // isNull: Android's optString turns a JSON null into "null".
                    kind = if (right.isNull("kind")) null else right.getString("kind"),
                    slug = if (right.isNull("slug")) null else right.getString("slug"),
                    until = if (right.isNull("until")) null else right.getLong("until"),
                )
            }
            return Rights(items, payload.getLong("iat"), payload.getLong("exp"))
        }

        /** JWS signatures are r and s side by side (32 bytes each); Java expects them in DER. */
        internal fun derOf(raw: ByteArray): ByteArray {
            require(raw.size == 64)
            fun integer(part: ByteArray): ByteArray {
                val digits = part.dropWhile { it == 0.toByte() }.toByteArray()
                val body = if (digits.isEmpty() || digits[0] < 0) byteArrayOf(0) + digits else digits
                return byteArrayOf(0x02, body.size.toByte()) + body
            }
            val sequence = integer(raw.copyOfRange(0, 32)) + integer(raw.copyOfRange(32, 64))
            return byteArrayOf(0x30, sequence.size.toByte()) + sequence
        }

        /**
         * Base64, standard or URL-safe, padded or not: java.util.Base64 needs Android 8 and
         * android.util.Base64 is missing from unit tests.
         */
        internal fun decodeBase64(text: String): ByteArray {
            val out = ByteArrayOutputStream(text.length * 3 / 4)
            var buffer = 0
            var bits = 0
            for (char in text.trim()) {
                if (char == '=') break
                val value = when (char) {
                    in 'A'..'Z' -> char - 'A'
                    in 'a'..'z' -> char - 'a' + 26
                    in '0'..'9' -> char - '0' + 52
                    '+', '-' -> 62
                    '/', '_' -> 63
                    else -> throw IllegalArgumentException("Not base64")
                }
                buffer = (buffer shl 6) or value
                bits += 6
                if (bits >= 8) {
                    bits -= 8
                    out.write((buffer shr bits) and 0xFF)
                }
            }
            return out.toByteArray()
        }
    }
}
