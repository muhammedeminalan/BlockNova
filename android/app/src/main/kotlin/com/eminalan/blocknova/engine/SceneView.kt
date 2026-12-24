package com.eminalan.blocknova.engine

import android.graphics.Canvas
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas

/** Her karede ilerleyen ve çizilen sahne. Sol alt köşe (0, 0)'dır. */
abstract class Scene {
    val root = Node()

    /** dp. */
    var height = 0f
        protected set

    open fun advance(dt: Float) = root.update(dt)

    fun draw(canvas: Canvas) {
        canvas.save()
        canvas.translate(0f, height)
        canvas.scale(1f, -1f)
        root.draw(canvas)
        canvas.restore()
    }
}

@Composable
fun SceneView(scene: Scene, modifier: Modifier = Modifier) {
    var frame by remember { mutableLongStateOf(0L) }
    LaunchedEffect(scene) {
        var last = 0L
        while (true) {
            withFrameNanos { now ->
                // Uygulama arka plandan dönünce tek dev adım atılmasın.
                val step = if (last == 0L) 0f else ((now - last) / 1e9f).coerceIn(0f, MAX_STEP)
                last = now
                scene.advance(step)
                frame = now
            }
        }
    }
    Canvas(modifier) {
        // Okunması yeterli: her karede yeniden çizim ister.
        frame
        drawIntoCanvas {
            val canvas = it.nativeCanvas
            canvas.save()
            canvas.scale(density, density)
            scene.draw(canvas)
            canvas.restore()
        }
    }
}

private const val MAX_STEP = 0.04f
