package com.eminalan.blocknova.services

import android.content.Context
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

enum class Haptic { LIGHT, MEDIUM, HEAVY, SUCCESS, ERROR }

/** Sahnenin ve düğmelerin sesli ve titreşimli tepkisi. */
class Feedback(context: Context, private val sounds: SoundPlayer, private val settings: SettingsManager) {
    private val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        context.getSystemService(VibratorManager::class.java).defaultVibrator
    } else {
        context.getSystemService(Vibrator::class.java)
    }

    fun play(effect: SoundEffect) = sounds.play(effect)

    fun play(haptic: Haptic) {
        if (settings.isHapticEnabled && vibrator.hasVibrator()) vibrator.vibrate(effect(haptic))
    }

    /** Düğmelerin ortak tepkisi. */
    fun tap(haptic: Haptic = Haptic.LIGHT) {
        play(haptic)
        play(SoundEffect.TAP)
    }

    private fun effect(haptic: Haptic): VibrationEffect = when (haptic) {
        Haptic.LIGHT -> impact(10, 70) { VibrationEffect.EFFECT_TICK }
        Haptic.MEDIUM -> impact(16, 130) { VibrationEffect.EFFECT_CLICK }
        Haptic.HEAVY -> impact(26, 220) { VibrationEffect.EFFECT_HEAVY_CLICK }
        Haptic.SUCCESS -> VibrationEffect.createWaveform(longArrayOf(0, 18, 90, 28), -1)
        Haptic.ERROR -> VibrationEffect.createWaveform(longArrayOf(0, 24, 70, 24, 70, 40), -1)
    }

    /** Hazır titreşimler telefona göre ayarlıdır; Android 10 öncesinde yoktur. */
    private fun impact(millis: Long, strength: Int, predefined: () -> Int): VibrationEffect =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            VibrationEffect.createPredefined(predefined())
        } else {
            VibrationEffect.createOneShot(millis, strength)
        }
}
