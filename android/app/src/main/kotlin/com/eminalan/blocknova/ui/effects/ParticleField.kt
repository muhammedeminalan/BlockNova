// Kıvılcım, damla, cam kırığı, konfeti ve para: hepsi aynı basit fizikle uçar. iOS: UI/Effects/ParticleField.swift

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min
import kotlin.math.sin

class ParticleField : Node() {
    enum class Look {
        /** Ömrünün sonuna doğru solar. */
        FADE,

        /** Solarken küçülür. */
        SHRINK,

        /** Hız yönünde uzar. */
        STREAK,

        /** Parlayıp söner. */
        GLINT,

        /** Kendi ekseninde döner. */
        COIN,

        /** Büyüyerek dağılan duman. */
        SMOKE,

        /** Uçtuğu yöne bakar; dokusu sağa dönüktür. */
        DART,
    }

    class Motion(
        var velocityX: Float = 0f,
        var velocityY: Float = 0f,
        /** Aşağı doğru ivme. */
        val gravity: Float = 0f,
        val drag: Float = 0f,
        val spin: Float = 0f,
        val life: Float,
        var delay: Float = 0f,
        /** Verilirse parçacık önce savrulur, sonra buraya çekilir. */
        val target: Pair<Float, Float>? = null,
        val look: Look = Look.FADE,
    )

    private class Particle(val node: SpriteNode, val motion: Motion) {
        val width = node.width
        val height = node.height
        var age = 0f
        var turn = 0f
    }

    private val particles = ArrayList<Particle>()
    val count: Int get() = particles.size

    fun emit(node: SpriteNode, motion: Motion) {
        if (particles.size >= LIMIT) return
        node.isHidden = motion.delay > 0
        addChild(node)
        particles += Particle(node, motion)
    }

    fun advance(dt: Float) {
        val iterator = particles.iterator()
        while (iterator.hasNext()) {
            val particle = iterator.next()
            step(particle, dt)
            if (particle.age >= particle.motion.life) {
                particle.node.removeFromParent()
                iterator.remove()
            }
        }
    }

    private fun step(particle: Particle, dt: Float) {
        val node = particle.node
        val motion = particle.motion
        if (motion.delay > 0) {
            motion.delay -= dt
            return
        }
        node.isHidden = false
        particle.age += dt
        val progress = min(1f, particle.age / motion.life)

        motion.target?.let { (targetX, targetY) ->
            // Hedefe giderek daha güçlü çekilir.
            val pull = progress * progress * 0.5f
            motion.velocityX += ((targetX - node.x) * 9 - motion.velocityX) * pull
            motion.velocityY += ((targetY - node.y) * 9 - motion.velocityY) * pull
        }
        val damping = exp(-dt * motion.drag)
        motion.velocityX *= damping
        motion.velocityY = motion.velocityY * damping - motion.gravity * dt
        node.x += motion.velocityX * dt
        node.y += motion.velocityY * dt

        node.alpha = min(1f, (1 - progress) * 1.6f)
        when (motion.look) {
            Look.FADE -> node.rotation += motion.spin * dt
            Look.SHRINK -> node.setScale(1 - progress * 0.6f)
            Look.STREAK -> {
                node.width = particle.width + hypot(motion.velocityX, motion.velocityY) * 0.05f
                node.height = particle.height * (1 - progress)
                node.rotation = atan2(motion.velocityY, motion.velocityX)
            }
            Look.GLINT -> {
                node.alpha = 1f
                node.setScale(sin(progress * PI.toFloat()).coerceAtLeast(0.01f))
            }
            Look.COIN -> {
                particle.turn += motion.spin * dt
                node.scaleX = abs(cos(particle.turn)) * 0.9f + 0.1f
            }
            Look.SMOKE -> {
                node.alpha = 0.4f * (1 - progress)
                node.setScale(0.5f + progress * 1.5f)
            }
            Look.DART -> {
                node.rotation = atan2(motion.velocityY, motion.velocityX)
                node.scaleY = if (motion.velocityX < 0) -1f else 1f
            }
        }
    }

    private companion object {
        const val LIMIT = 700
    }
}
