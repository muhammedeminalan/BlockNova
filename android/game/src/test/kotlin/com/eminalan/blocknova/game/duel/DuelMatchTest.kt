package com.eminalan.blocknova.game.duel

import com.eminalan.blocknova.game.GridPoint
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertIs
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

class DuelMatchTest {
    /** Sahte sunucu: gidenleri biriktirir, gelenleri test verir. */
    private class FakeServer : DuelConnector {
        class Link(val onOpen: () -> Unit, val onMessage: (String) -> Unit, val onClosed: () -> Unit) : DuelConnection {
            val sent = mutableListOf<String>()
            var isClosed = false
            override fun send(text: String) {
                sent += text
            }
            override fun close() {
                isClosed = true
            }
        }

        val links = mutableListOf<Link>()
        val link get() = links.last()

        override fun open(onOpen: () -> Unit, onMessage: (String) -> Unit, onClosed: () -> Unit) =
            Link(onOpen, onMessage, onClosed).also { links += it }
    }

    private var time = 1_000L
    private val server = FakeServer()

    private fun match(code: String? = null) = DuelMatch("Ada", code, server) { time }.apply {
        start()
        server.link.onOpen()
    }

    private fun receive(text: String) = server.link.onMessage(text)

    private fun DuelMatch.pass(millis: Long) {
        time += millis
        tick()
    }

    private fun startMessage(round: Int = 1) =
        """{"type":"start","round":$round,"countdownMs":3000,"durationMs":120000,"pieces":[["single","single","single"]]}"""

    private val room = """{"type":"room","code":"ABC234","token":"gizli","expiresMs":600000}"""

    /** Odaya girmiş ve oyunu başlamış maç. */
    private fun playing(): DuelMatch = match().apply {
        receive(room)
        receive("""{"type":"opponent","name":"Efe","connected":true}""")
        receive(startMessage())
        pass(3000)
        assertEquals(DuelMatch.Phase.Playing, phase)
    }

    private fun DuelMatch.play(col: Int) {
        val origin = GridPoint(0, col)
        assertNotNull(assertNotNull(session).place(session!!.tray.indexOfFirst { it != null }, origin))
        moveMade(0, origin)
    }

    private fun reconnect(match: DuelMatch) {
        server.link.onClosed()
        match.pass(1000)
        server.link.onOpen()
        receive(room)
        receive("""{"type":"opponent","name":"Efe","connected":true}""")
    }

    @Test
    fun creatingShowsTheCode() {
        val match = match()
        assertEquals(listOf("""{"type":"create","proto":1,"rules":1,"name":"Ada"}"""), server.link.sent)
        receive(room)
        assertEquals(DuelMatch.Phase.Waiting, match.phase)
        assertEquals("ABC234", match.code)
    }

    @Test
    fun joiningSendsTheCode() {
        match("ABC234")
        assertEquals(listOf("""{"type":"join","proto":1,"rules":1,"name":"Ada","code":"ABC234"}"""), server.link.sent)
    }

    @Test
    fun wrongCodeFailsWithoutRetrying() {
        val match = match("ABC234")
        receive("""{"type":"error","reason":"room_not_found"}""")
        assertEquals(DuelMatch.Phase.Failed("room_not_found"), match.phase)
        server.link.onClosed()
        match.pass(60_000)
        assertEquals(1, server.links.size)
    }

    @Test
    fun sleepingServerIsWaitedFor() {
        val match = DuelMatch("Ada", null, server) { time }.apply { start() }
        repeat(6) {
            time += 10_000
            server.link.onClosed()
            assertEquals(DuelMatch.Phase.Connecting, match.phase)
            match.pass(1000)
        }
        server.link.onOpen()
        assertEquals(listOf("""{"type":"create","proto":1,"rules":1,"name":"Ada"}"""), server.link.sent)
        receive(room)
        assertEquals(DuelMatch.Phase.Waiting, match.phase)
    }

    @Test
    fun unreachableServerFails() {
        val match = DuelMatch("Ada", null, server) { time }.apply { start() }
        time += 90_000
        server.link.onClosed()
        assertEquals(DuelMatch.Phase.Failed(DuelMatch.UNREACHABLE), match.phase)
    }

    /** Selam gittiyse oda kurulmuş olabilir; yeniden denemek ikinci bir oda açardı. */
    @Test
    fun lostGreetingIsNotRepeated() {
        val match = match()
        server.link.onClosed()
        assertEquals(DuelMatch.Phase.Failed(DuelMatch.UNREACHABLE), match.phase)
    }

    @Test
    fun leavingStopsWaitingForTheServer() {
        val match = DuelMatch("Ada", null, server) { time }.apply { start() }
        server.link.onClosed()
        match.leave()
        match.pass(5000)
        assertEquals(1, server.links.size)
    }

    @Test
    fun clockRunsCountdownThenGameThenDone() {
        val match = match()
        receive(room)
        receive(startMessage())
        assertEquals(DuelMatch.Phase.Countdown(3), match.phase)
        assertTrue(match.session!!.isPaused)
        match.pass(2001)
        assertEquals(DuelMatch.Phase.Countdown(1), match.phase)
        match.pass(999)
        assertEquals(DuelMatch.Phase.Playing, match.phase)
        assertEquals(120, match.secondsLeft)
        assertFalse(match.session!!.isPaused)
        match.pass(120_000)
        assertEquals(DuelMatch.Phase.Finishing, match.phase)
        assertTrue(match.session!!.isPaused)
        assertEquals("""{"type":"done","round":1,"seq":0}""", server.link.sent.last())
    }

    @Test
    fun movesCarryMyScoreAndBoard() {
        playing().play(col = 0)
        assertEquals(
            """{"type":"move","round":1,"seq":1,"slot":0,"row":0,"col":0,"score":5,"board":"0000000000000001"}""",
            server.link.sent.last(),
        )
    }

    @Test
    fun onlyTheServerDeclaresTheWinner() {
        val match = playing()
        receive("""{"type":"progress","score":900,"board":"8000000000000001"}""")
        assertEquals(900, match.opponentScore)
        assertEquals(Long.MIN_VALUE or 1L, match.opponentBoard)
        receive("""{"type":"result","outcome":"won","score":5,"opponentScore":900,"reason":"opponent_dropped"}""")
        assertEquals(
            DuelMatch.Phase.Finished(DuelResult(DuelResult.Outcome.WON, 5, 900, "opponent_dropped")), match.phase,
        )
        assertTrue(match.session!!.isPaused)
    }

    /** Kopukken yapılan hamleler, sunucunun aldıkları atlanarak sırayla gider. */
    @Test
    fun missingMovesAreSentAfterReconnecting() {
        val match = playing()
        match.play(col = 0)
        match.play(col = 1)
        receive("""{"type":"ack","seq":1}""")
        val first = server.link
        first.onClosed()
        assertFalse(match.isConnected)
        match.play(col = 2)

        match.pass(1000)
        server.link.onOpen()
        assertEquals(listOf("""{"type":"resume","proto":1,"rules":1,"code":"ABC234","token":"gizli"}"""), server.link.sent)
        match.play(col = 3)
        assertEquals(1, server.link.sent.size, "sunucu nerede kaldığını söylemeden hamle gitmemeli")

        receive(room)
        receive(startMessage())
        receive("""{"type":"ack","seq":1}""")
        assertEquals(listOf(2, 3, 4), server.link.sent.drop(1).map { Regex("\"seq\":(\\d+)").find(it)!!.groupValues[1].toInt() })
        assertEquals(4, match.session!!.board.let { board -> GameBoardCount.of(board) }, "tur baştan başlamamalı")
    }

    /** Süre kopukken biterse "bitti" haberi dönünce gider; yoksa oyuncu haksız yere kaybederdi. */
    @Test
    fun doneIsSentAfterReconnecting() {
        val match = playing()
        match.pass(119_500)
        server.link.onClosed()
        match.pass(1000)
        assertEquals(DuelMatch.Phase.Finishing, match.phase)
        server.link.onOpen()
        receive(room)
        receive(startMessage())
        receive("""{"type":"ack"}""")
        assertEquals("""{"type":"done","round":1,"seq":0}""", server.link.sent.last())
    }

    private fun failFor(match: DuelMatch, seconds: Int) = repeat(seconds) {
        server.link.onClosed()
        match.pass(1000)
    }

    /** Sunucu sonucu bir dakika saklar; ağ geç gelse de oyuncu sonucunu görmeli. */
    @Test
    fun keepsTryingWhileTheServerRemembersTheResult() {
        val match = playing()
        failFor(match, 60)
        assertFalse(match.phase is DuelMatch.Phase.Failed)
        server.link.onOpen()
        receive(room)
        receive("""{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"opponent_dropped"}""")
        assertIs<DuelMatch.Phase.Finished>(match.phase)
    }

    @Test
    fun givesUpWhenTheServerNeverAnswers() {
        val match = playing()
        failFor(match, 90)
        assertEquals(DuelMatch.Phase.Failed(DuelMatch.UNREACHABLE), match.phase)
    }

    /** Kopukken basılan "Tekrar oyna" kaybolursa iki oyuncu da birbirini boşuna bekler. */
    @Test
    fun rematchAskedOfflineIsSentAfterReconnecting() {
        val match = playing()
        val result = """{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"score"}"""
        receive(result)
        server.link.onClosed()
        match.rematch()
        match.pass(1000)
        server.link.onOpen()
        receive(room)
        receive(result)
        assertEquals("""{"type":"rematch"}""", server.link.sent.last())
    }

    @Test
    fun oldConnectionCannotDisturbTheNewOne() {
        val match = playing()
        val old = server.link
        reconnect(match)
        old.onClosed()
        old.onMessage("""{"type":"closed","reason":"expired"}""")
        assertTrue(match.isConnected)
        assertEquals(DuelMatch.Phase.Playing, match.phase)
    }

    /** Oyuncu WhatsApp'tayken "buradayım" dememeliyiz; maç onsuz başlardı. */
    @Test
    fun checkIsAnsweredOnlyOnScreen() {
        val match = match()
        receive(room)
        match.setVisible(false)
        receive("""{"type":"check"}""")
        assertEquals(1, server.link.sent.size)
        match.setVisible(true)
        assertEquals("""{"type":"ready"}""", server.link.sent.last())
    }

    @Test
    fun rematchStartsClean() {
        val match = playing()
        match.play(col = 0)
        receive("""{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"score"}""")
        receive("""{"type":"rematch"}""")
        assertTrue(match.opponentWantsRematch)
        match.rematch()
        val old = match.session
        receive(startMessage(round = 2))
        assertEquals(DuelMatch.Phase.Countdown(3), match.phase)
        assertTrue(match.session !== old && match.session!!.score == 0)
        assertFalse(match.opponentWantsRematch)
    }

    /** Sonuç ekrandayken oda kapanırsa sonuç kaybolmamalı. */
    @Test
    fun resultStaysWhenTheRoomCloses() {
        val match = playing()
        receive("""{"type":"result","outcome":"draw","reason":"score"}""")
        receive("""{"type":"closed","reason":"expired"}""")
        assertIs<DuelMatch.Phase.Finished>(match.phase)
        assertFalse(match.canRematch)
    }

    /** Kopup dönünce sunucu sonucu yeniden yollar; geçmişe iki kez yazılmamalı. */
    @Test
    fun eachRoundIsReportedOnce() {
        val match = playing()
        val results = mutableListOf<DuelResult>()
        match.onFinish = { results += it }
        val lost = """{"type":"result","outcome":"lost","score":5,"opponentScore":10,"reason":"score"}"""
        receive(lost)
        receive(lost)
        assertEquals(listOf(DuelResult(DuelResult.Outcome.LOST, 5, 10, "score")), results)

        receive(startMessage(round = 2))
        receive(lost)
        assertEquals(2, results.size)
        match.leave()
        assertEquals(2, results.size)
    }

    @Test
    fun leavingMidGameIsReportedAsALoss() {
        val match = playing()
        val results = mutableListOf<DuelResult>()
        match.onFinish = { results += it }
        match.play(col = 0)
        receive("""{"type":"progress","score":900,"board":"8000000000000001"}""")
        val score = assertNotNull(match.session).score
        match.leave()
        assertEquals(listOf(DuelResult(DuelResult.Outcome.LOST, score, 900, DuelResult.YOU_LEFT)), results)
    }

    /** Geri sayımda çıkınca oda kapanır; kimse kazanmaz. */
    @Test
    fun leavingBeforeTheGameStartsIsNotReported() {
        val match = match()
        val results = mutableListOf<DuelResult>()
        match.onFinish = { results += it }
        receive(room)
        receive(startMessage())
        match.leave()
        assertTrue(results.isEmpty())
    }

    @Test
    fun leavingTellsTheServer() {
        val match = playing()
        match.leave()
        assertEquals("""{"type":"leave"}""", server.link.sent.last())
        assertTrue(server.link.isClosed)
        match.pass(60_000)
        assertEquals(1, server.links.size)
    }

    @Test
    fun unknownPieceAsksForAnUpdate() {
        val match = match()
        receive(room)
        receive("""{"type":"start","round":1,"countdownMs":1,"durationMs":1,"pieces":[["yeniParca","single","single"]]}""")
        assertEquals(DuelMatch.Phase.Failed("upgrade_required"), match.phase)
    }

    @Test
    fun badMessagesAreIgnored() {
        assertNull(ServerMessage.decode("bozuk"))
        assertEquals("room", ServerMessage.decode("""{"type":"room","yeniAlan":1}""")?.type)
    }

    @Test
    fun codeIsCleaned() {
        assertEquals("ABC234", RoomCode.clean(" abc-234 "))
        assertEquals("ABC234", RoomCode.clean("ABC2345"))
        assertEquals("", RoomCode.clean("iIlLoO01ı"))
    }

    private object GameBoardCount {
        fun of(board: com.eminalan.blocknova.game.GameBoard) =
            com.eminalan.blocknova.game.GameBoard.allPoints.count { board[it] != null }
    }
}
