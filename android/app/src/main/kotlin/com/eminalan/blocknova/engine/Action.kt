// Düğümlere zamanla iş yaptıran eylemler; SKAction'ın oyunda kullanılan kadarı.

package com.eminalan.blocknova.engine

import kotlin.math.PI
import kotlin.math.cos

enum class Easing(val curve: (Float) -> Float) {
    LINEAR({ it }),
    IN({ it * it }),
    OUT({ 1 - (1 - it) * (1 - it) }),
    IN_OUT({ (1 - cos(it * PI.toFloat())) / 2 }),
}

/** Tarif; aynı eylem birden çok düğümde çalıştırılabilir. */
fun interface Action {
    fun start(): Running

    fun interface Running {
        /** Bittiyse adımın artan süresini, sürüyorsa eksi bir sayı döndürür. */
        fun step(node: Node, dt: Float): Float
    }

    companion object {
        private const val STILL_RUNNING = -1f

        fun wait(duration: Float) = timed(duration) { {} }

        fun run(block: () -> Unit) = instant { block() }

        fun removeFromParent() = instant { it.removeFromParent() }

        fun moveTo(x: Float, y: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val fromX = node.x
            val fromY = node.y
            { node.moveTo(mix(fromX, x, it), mix(fromY, y, it)) }
        }

        fun moveBy(dx: Float, dy: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val fromX = node.x
            val fromY = node.y
            { node.moveTo(fromX + dx * it, fromY + dy * it) }
        }

        fun moveToX(x: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val from = node.x
            { node.x = mix(from, x, it) }
        }

        fun rotateTo(angle: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val from = node.rotation
            { node.rotation = mix(from, angle, it) }
        }

        fun rotateBy(angle: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val from = node.rotation
            { node.rotation = from + angle * it }
        }

        fun scaleTo(scale: Float, duration: Float, easing: Easing = Easing.LINEAR) = scaleTo(scale, scale, duration, easing)

        fun scaleTo(x: Float, y: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val fromX = node.scaleX
            val fromY = node.scaleY
            {
                node.scaleX = mix(fromX, x, it)
                node.scaleY = mix(fromY, y, it)
            }
        }

        fun fadeTo(alpha: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val from = node.alpha
            { node.alpha = mix(from, alpha, it) }
        }

        fun fadeIn(duration: Float) = fadeTo(1f, duration)

        fun fadeOut(duration: Float) = fadeTo(0f, duration)

        fun resizeWidth(width: Float, duration: Float, easing: Easing = Easing.LINEAR) = timed(duration, easing) { node ->
            val sprite = node as SpriteNode
            val from = sprite.width
            { sprite.width = mix(from, width, it) }
        }

        fun resizeHeight(height: Float, duration: Float) = timed(duration) { node ->
            val sprite = node as SpriteNode
            val from = sprite.height
            { sprite.height = mix(from, height, it) }
        }

        /** `body` düğümü ve geçen süreyi alır. */
        fun custom(duration: Float, body: (Node, Float) -> Unit) = timed(duration) { node -> { body(node, it * duration) } }

        fun sequence(vararg steps: Action) = Action {
            var index = 0
            var current = steps.firstOrNull()?.start()
            Running { node, dt ->
                var left = dt
                while (true) {
                    val step = current ?: break
                    left = step.step(node, left)
                    if (left < 0) return@Running STILL_RUNNING
                    index += 1
                    current = steps.getOrNull(index)?.start()
                }
                left
            }
        }

        fun group(vararg parts: Action) = Action {
            val running = parts.mapTo(ArrayList()) { it.start() }
            Running { node, dt ->
                var left = dt
                val iterator = running.iterator()
                while (iterator.hasNext()) {
                    val rest = iterator.next().step(node, dt)
                    if (rest >= 0) {
                        iterator.remove()
                        left = minOf(left, rest)
                    }
                }
                if (running.isEmpty()) left else STILL_RUNNING
            }
        }

        /** `action` süresi sıfır olamaz. */
        fun repeatForever(action: Action) = Action {
            var current = action.start()
            Running { node, dt ->
                var left = dt
                while (true) {
                    val rest = current.step(node, left)
                    if (rest < 0) break
                    current = action.start()
                    // Hiç süre harcanmadıysa sonsuz döngüye girilmesin.
                    if (rest >= left) break
                    left = rest
                }
                STILL_RUNNING
            }
        }

        private fun instant(body: (Node) -> Unit) = Action {
            Running { node, dt ->
                body(node)
                dt
            }
        }

        /** `begin`, eylem gerçekten başladığında çağrılır; başlangıç değerleri o an okunur. */
        private fun timed(duration: Float, easing: Easing = Easing.LINEAR, begin: (Node) -> (Float) -> Unit) = Action {
            var elapsed = 0f
            var apply: ((Float) -> Unit)? = null
            Running { node, dt ->
                val body = apply ?: begin(node).also { apply = it }
                elapsed += dt
                body(easing.curve(if (duration <= 0) 1f else minOf(1f, elapsed / duration)))
                if (elapsed >= duration) elapsed - duration else STILL_RUNNING
            }
        }

        private fun mix(from: Float, to: Float, progress: Float) = from + (to - from) * progress
    }
}
