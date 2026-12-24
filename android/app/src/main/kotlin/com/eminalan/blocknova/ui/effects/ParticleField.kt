// Kıvılcımlar ve korlar: hepsi aynı basit fizikle uçar. iOS: UI/Effects/ParticleField.swift

package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.Node
import com.eminalan.blocknova.engine.SpriteNode
import kotlin.math.atan2
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.min

class ParticleField : Node() {
    enum class Look {
        /** Ömrünün sonuna doğru solar. */
        FADE,

        /** Hız yönünde uzar. */
        STREAK,
    }

    class Motion(
        var velocityX: Float = 0f,
        var velocityY: Float = 0f,
        val drag: Float = 0f,
        val life: Float,
        /** Verilirse parçacık önce savrulur, sonra buraya çekilir. */
        val target: Pair<Float, Float>? = null,
        val look: Look = Look.FADE,
    )

    private class Particle(val node: SpriteNode, val motion: Motion) {
        val width = node.width
        val height = node.height
        var age = 0f
    }

    private val particles = ArrayList<Particle>()
    val count: Int get() = particles.size

    fun emit(node: SpriteNode, motion: Motion) {
        if (particles.size >= LIMIT) return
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
        motion.velocityY *= damping
        node.x += motion.velocityX * dt
        node.y += motion.velocityY * dt

        node.alpha = min(1f, (1 - progress) * 1.6f)
        if (motion.look == Look.STREAK) {
            node.width = particle.width + hypot(motion.velocityX, motion.velocityY) * 0.05f
            node.height = particle.height * (1 - progress)
            node.rotation = atan2(motion.velocityY, motion.velocityX)
        }
    }

    private companion object {
        const val LIMIT = 700
    }
}
