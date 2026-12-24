package com.eminalan.blocknova.services

import android.content.Context
import androidx.compose.runtime.mutableStateOf
import androidx.core.content.edit
import com.eminalan.blocknova.game.KeyValueStore

/** Telefonun uygulama yedeğine (Google hesabı) dahildir; rekor yeni telefona taşınır. */
class PreferencesStore(context: Context) : KeyValueStore {
    private val preferences = context.getSharedPreferences("blocknova", Context.MODE_PRIVATE)
    override fun read(key: String): String? = preferences.getString(key, null)
    override fun write(key: String, value: String?) = preferences.edit { putString(key, value) }
}

class SettingsManager(private val store: KeyValueStore) {
    private val sound = mutableStateOf(read(SOUND))
    private val music = mutableStateOf(read(MUSIC))
    private val haptic = mutableStateOf(read(HAPTIC))

    var isSoundEnabled: Boolean
        get() = sound.value
        set(value) = write(SOUND, value).also { sound.value = value }

    var isMusicEnabled: Boolean
        get() = music.value
        set(value) = write(MUSIC, value).also { music.value = value }

    var isHapticEnabled: Boolean
        get() = haptic.value
        set(value) = write(HAPTIC, value).also { haptic.value = value }

    /** Hiç seçilmediyse açıktır. */
    private fun read(key: String) = store.read(key) != "false"
    private fun write(key: String, value: Boolean) = store.write(key, value.toString())

    private companion object {
        const val SOUND = "is_sound_enabled"
        const val MUSIC = "is_music_enabled"
        const val HAPTIC = "is_haptic_enabled"
    }
}
