package com.keyzavia.keyboard

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import com.keyzavia.keyboard.engine.KeyAction
import java.io.File

/** Key sounds and vibrations (INTAKE §6.1, §6.4), on the finger going down. */
class KeyFeedback(context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= 31) {
        (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
    } else {
        @Suppress("DEPRECATION")
        context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
    }.takeIf { it?.hasVibrator() == true }

    private var soundPool: SoundPool? = null
    private var sample: File? = null
    private var sampleId = 0
    private var volume = 0f
    private var vibration: VibrationEffect? = null
    private var vibrationMillis = 0L

    /** [soundFile] null: the system key click. [volume] 0 or [vibrationIntensity] null: off. */
    fun configure(soundFile: File?, volume: Float, vibrationIntensity: Float?) {
        this.volume = volume
        if (soundFile != sample) {
            sample = soundFile
            soundPool?.release()
            soundPool = soundFile?.let { file ->
                SoundPool.Builder().setMaxStreams(2).setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                ).build().also { sampleId = it.load(file.path, 1) }
            }
        }
        vibrationMillis = vibrationIntensity?.let { (5 + 25 * it).toLong() } ?: 0L
        vibration = if (vibrationIntensity == null || Build.VERSION.SDK_INT < 26) {
            null
        } else if (vibrator?.hasAmplitudeControl() == true) {
            VibrationEffect.createOneShot(15, (vibrationIntensity * 254).toInt().coerceIn(1, 255))
        } else {
            VibrationEffect.createOneShot(vibrationMillis, VibrationEffect.DEFAULT_AMPLITUDE)
        }
    }

    fun keyDown(action: KeyAction) {
        if (volume > 0f && audio.ringerMode == AudioManager.RINGER_MODE_NORMAL) {
            val pool = soundPool
            if (pool != null) {
                pool.play(sampleId, volume, volume, 1, 0, 1f)
            } else {
                audio.playSoundEffect(systemEffect(action), volume)
            }
        }
        vibrate()
    }

    private fun vibrate() {
        val device = vibrator ?: return
        val effect = vibration
        when {
            effect != null && Build.VERSION.SDK_INT >= 26 -> device.vibrate(effect)
            vibrationMillis > 0 -> @Suppress("DEPRECATION") device.vibrate(vibrationMillis)
        }
    }

    companion object {
        /** When neither the user nor the theme chose a vibration strength. */
        const val DEFAULT_VIBRATION = 0.5f
    }

    fun release() {
        soundPool?.release()
        soundPool = null
        sample = null
    }

    private fun systemEffect(action: KeyAction) = when (action) {
        KeyAction.Delete -> AudioManager.FX_KEYPRESS_DELETE
        KeyAction.Space -> AudioManager.FX_KEYPRESS_SPACEBAR
        KeyAction.Enter -> AudioManager.FX_KEYPRESS_RETURN
        else -> AudioManager.FX_KEYPRESS_STANDARD
    }
}
