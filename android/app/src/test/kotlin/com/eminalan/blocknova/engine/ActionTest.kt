package com.eminalan.blocknova.engine

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

class ActionTest {
    private val node = Node()

    @Test
    fun moveStartsFromTheCurrentPositionAndStopsAtTheTarget() {
        node.x = 10f
        node.run(Action.moveTo(20f, 40f, 1f))
        node.update(0.5f)
        assertEquals(15f, node.x, 0.001f)
        assertEquals(20f, node.y, 0.001f)
        node.update(5f)
        assertEquals(20f, node.x, 0.001f)
        assertEquals(40f, node.y, 0.001f)
    }

    /** Bir adımın artan süresi sonrakine geçmezse uzun diziler ekranda geri kalır. */
    @Test
    fun sequenceCarriesLeftoverTimeToTheNextStep() {
        node.run(Action.sequence(Action.wait(0.3f), Action.moveTo(10f, 0f, 1f)))
        node.update(0.8f)
        assertEquals(5f, node.x, 0.001f)
    }

    @Test
    fun groupRunsTogetherAndEndsWithTheLongest() {
        val log = mutableListOf<String>()
        node.run(
            Action.sequence(
                Action.group(Action.fadeTo(0f, 0.2f), Action.scaleTo(3f, 1f)),
                Action.run { log += "bitti" },
            ),
        )
        node.update(0.5f)
        assertEquals(0f, node.alpha, 0.001f)
        assertEquals(2f, node.scaleX, 0.001f)
        assertTrue(log.isEmpty())
        node.update(0.5f)
        assertEquals(listOf("bitti"), log)
    }

    @Test
    fun sameKeyReplacesTheRunningAction() {
        val log = mutableListOf<String>()
        node.run(Action.sequence(Action.wait(0.2f), Action.run { log += "eski" }), key = "deal")
        node.run(Action.sequence(Action.wait(0.2f), Action.run { log += "yeni" }), key = "deal")
        node.update(1f)
        assertEquals(listOf("yeni"), log)
    }

    @Test
    fun repeatForeverKeepsGoing() {
        var count = 0
        node.run(Action.repeatForever(Action.sequence(Action.wait(0.1f), Action.run { count += 1 })))
        repeat(10) { node.update(0.105f) }
        assertEquals(10, count)
    }

    @Test
    fun nodeCanRemoveItselfWhileItsParentUpdates() {
        val parent = Node()
        val sibling = Node()
        parent.addChild(node)
        parent.addChild(sibling)
        node.run(Action.removeFromParent())
        sibling.run(Action.moveTo(1f, 0f, 0.1f))
        parent.update(0.1f)
        assertNull(node.parent)
        assertEquals(1f, sibling.x, 0.001f)
    }

    @Test
    fun scaleCanDifferPerAxis() {
        node.run(Action.scaleTo(3f, 0.5f, 1f))
        node.update(0.5f)
        assertEquals(2f, node.scaleX, 0.001f)
        assertEquals(0.75f, node.scaleY, 0.001f)
    }

    @Test
    fun rotateByAddsAndRotateToEndsAtTheAngle() {
        node.rotation = 1f
        node.run(Action.sequence(Action.rotateBy(0.5f, 1f), Action.rotateTo(-1f, 1f)))
        node.update(1f)
        assertEquals(1.5f, node.rotation, 0.001f)
        node.update(1f)
        assertEquals(-1f, node.rotation, 0.001f)
    }

    @Test
    fun moveToXLeavesTheHeightAlone() {
        node.y = 7f
        node.run(Action.moveToX(10f, 1f))
        node.update(1f)
        assertEquals(10f, node.x, 0.001f)
        assertEquals(7f, node.y, 0.001f)
    }
}
