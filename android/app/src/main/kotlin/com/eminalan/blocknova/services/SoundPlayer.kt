// Temanın ses efektleri ve arka plan müziği. Dosyalar iOS ile ortaktır (BlockNova/Resources/Sounds).
//
// Ses donanımı ilk çalışta bekletebilir. Bu yüzden bütün işler kendi iş parçacığında yapılır;
// ana iş parçacığında yapılırsa sürükleme takılır.

package com.eminalan.blocknova.services

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Handler
import android.os.HandlerThread
import android.util.Log
import com.eminalan.blocknova.ui.theme.Theme
import java.io.IOException

/** `key`, dosya adının ikinci yarısıdır: "nova-clear.wav". */
enum class SoundEffect(val key: String) {
    TAP("tap"), PICK("pick"), PLACE("place"), INVALID("invalid"),
    CLEAR("clear"), COMBO("combo"), RECORD("record"), GAME_OVER("over"),
}

class SoundPlayer(context: Context, private val settings: SettingsManager) {
    private val assets = context.applicationContext.assets
    private val audio = context.getSystemService(AudioManager::class.java)
    private val handler = Handler(HandlerThread("BlockNova.audio").apply { start() }.looper)
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_GAME)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    // Aşağıdakilere yalnızca `handler` dokunur.
    private val pool = SoundPool.Builder().setMaxStreams(8).setAudioAttributes(attributes).build()
    private var effects = emptyMap<SoundEffect, Int>()
    private var music: MediaPlayer? = null
    private var musicVolume = 0f

    /** Yüklenmesi beklenen ses; tema değişince ilk tıklama kaybolmasın. */
    private var pending: Int? = null

    init {
        pool.setOnLoadCompleteListener { _, sample, _ ->
            handler.post {
                if (sample == pending) start(sample)
            }
        }
    }

    private var isActive = false

    fun use(theme: Theme) {
        handler.post {
            effects.values.forEach(pool::unload)
            pending = null
            effects = SoundEffect.entries.mapNotNull { effect ->
                open("${theme.id.key}-${effect.key}.wav") { pool.load(it, 1) }?.let { effect to it }
            }.toMap()
            val wasPlaying = music?.isPlaying == true
            music?.release()
            music = open("${theme.id.key}-music.wav") { file ->
                MediaPlayer().apply {
                    setAudioAttributes(attributes)
                    setDataSource(file.fileDescriptor, file.startOffset, file.length)
                    isLooping = true
                    prepare()
                }
            }
            // `updateMusic` az önce susturduğumuz müziği oyuncununki sanabilir; süren müzik burada sürdürülür.
            if (wasPlaying) startMusic()
        }
        updateMusic()
    }

    fun play(effect: SoundEffect) {
        if (!settings.isSoundEnabled) return
        handler.post { effects[effect]?.let(::start) }
    }

    private fun start(sample: Int) {
        val isLoaded = pool.play(sample, EFFECT_VOLUME, EFFECT_VOLUME, 1, 0, 1f) != 0
        pending = if (isLoaded) null else sample
    }

    fun setActive(active: Boolean) {
        isActive = active
        updateMusic()
    }

    /** Oyuncu kendi müziğini dinliyorsa oyununki susar. */
    fun updateMusic() {
        val wanted = settings.isMusicEnabled && isActive
        handler.post {
            val music = music ?: return@post
            handler.removeCallbacks(fadeIn)
            if (!wanted) {
                if (music.isPlaying) music.pause()
            } else if (!music.isPlaying && !audio.isMusicActive) {
                startMusic()
            }
        }
    }

    private fun startMusic() {
        val music = music ?: return
        handler.removeCallbacks(fadeIn)
        musicVolume = 0f
        music.setVolume(0f, 0f)
        music.start()
        handler.post(fadeIn)
    }

    private val fadeIn = object : Runnable {
        override fun run() {
            musicVolume = minOf(MUSIC_VOLUME, musicVolume + MUSIC_VOLUME / FADE_STEPS)
            music?.setVolume(musicVolume, musicVolume)
            if (musicVolume < MUSIC_VOLUME) handler.postDelayed(this, FADE_MILLIS / FADE_STEPS)
        }
    }

    private fun <T> open(name: String, body: (android.content.res.AssetFileDescriptor) -> T): T? = try {
        assets.openFd(name).use(body)
    } catch (error: IOException) {
        Log.e("BlockNova", "Ses açılamadı: $name", error)
        null
    }

    private companion object {
        const val EFFECT_VOLUME = 0.8f
        const val MUSIC_VOLUME = 0.3f
        const val FADE_MILLIS = 1200L
        const val FADE_STEPS = 24
    }
}
