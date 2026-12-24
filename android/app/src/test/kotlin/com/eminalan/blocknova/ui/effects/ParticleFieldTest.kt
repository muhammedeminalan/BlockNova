package com.eminalan.blocknova.ui.effects

import com.eminalan.blocknova.engine.SpriteNode
import com.eminalan.blocknova.ui.effects.ParticleField.Look
import com.eminalan.blocknova.ui.effects.ParticleField.Motion
import kotlin.math.PI
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class ParticleFieldTest {
    private val field = ParticleField()
    private val sprite = SpriteNode(null, 10f, 10f)

    @Test
    fun gravityPullsDown() {
        field.emit(sprite, Motion(velocityX = 10f, gravity = 100f, life = 10f))
        field.advance(1f)
        assertEquals(10f, sprite.x, 0.001f)
        assertEquals(-100f, sprite.y, 0.001f)
    }

    /** Bekleyen parçacık görünmez ve yaşlanmaz. */
    @Test
    fun delayedParticleWaitsHidden() {
        field.emit(sprite, Motion(velocityX = 10f, life = 0.5f, delay = 1f))
        field.advance(0.9f)
        assertTrue(sprite.isHidden)
        assertEquals(0f, sprite.x)
        field.advance(0.2f)
        field.advance(0.1f)
        assertFalse(sprite.isHidden)
        assertEquals(1f, sprite.x, 0.001f)
        assertEquals(1, field.count)
    }

    @Test
    fun deadParticleLeavesTheField() {
        field.emit(sprite, Motion(life = 0.5f))
        field.advance(0.6f)
        assertEquals(0, field.count)
        assertEquals(null, sprite.parent)
    }

    @Test
    fun dartLooksWhereItGoesWithoutTurningUpsideDown() {
        field.emit(sprite, Motion(velocityX = -10f, life = 1f, look = Look.DART))
        field.advance(0.1f)
        assertEquals(PI.toFloat(), sprite.rotation, 0.001f)
        assertEquals(-1f, sprite.scaleY)
    }

    @Test
    fun spinTurnsFadingParticles() {
        field.emit(sprite, Motion(spin = 2f, life = 10f))
        field.advance(0.5f)
        assertEquals(1f, sprite.rotation, 0.001f)
    }
}
