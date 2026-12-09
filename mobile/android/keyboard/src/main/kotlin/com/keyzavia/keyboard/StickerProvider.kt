package com.keyzavia.keyboard

import androidx.core.content.FileProvider

/**
 * Lets the app being typed in read the sticker sent to it, and nothing else: only the sticker
 * packs folder is reachable (res/xml/kz_stickers.xml), and only through a link granted for one
 * file. Its own class, so it never clashes with another FileProvider of the app.
 */
class StickerProvider : FileProvider()
