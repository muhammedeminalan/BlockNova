// Geçmiş düellolar: toplamlar ve maç listesi. iOS: UI/Duel/DuelHistoryView.swift

package com.eminalan.blocknova.ui.duel

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.game.duel.DuelHistoryStore
import com.eminalan.blocknova.game.duel.DuelRecord
import com.eminalan.blocknova.game.duel.DuelResult
import com.eminalan.blocknova.game.duel.DuelResult.Outcome
import com.eminalan.blocknova.ui.theme.BackdropView
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText
import com.eminalan.blocknova.ui.theme.formatNumber
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

@Composable
fun DuelHistoryScreen(history: DuelHistoryStore, onTap: () -> Unit, onClose: () -> Unit) {
    val theme = LocalTheme.current
    var records by remember { mutableStateOf(history.records) }
    var asksToClear by remember { mutableStateOf(false) }
    BackHandler { if (asksToClear) asksToClear = false else onClose() }

    Box(Modifier.fillMaxSize()) {
        BackdropView(theme)
        LazyColumn(
            Modifier.fillMaxSize().safeDrawingPadding(),
            contentPadding = PaddingValues(20.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            item {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    ThemedText(stringResource(R.string.history_title), 28f, theme.ink, Modifier.semantics { heading() })
                    Spacer(Modifier.weight(1f))
                    IconButton(R.drawable.ic_close, stringResource(R.string.close), onClose, diameter = 44.dp)
                }
            }
            if (records.isEmpty()) {
                item {
                    ThemedText(
                        stringResource(R.string.history_empty), 16f, theme.soft, Modifier.fillMaxWidth().padding(vertical = 50.dp),
                        weight = Theme.TextWeight.BODY, maxLines = 3,
                    )
                }
            } else {
                item {
                    Row(Modifier.fillMaxWidth().padding(vertical = 10.dp)) {
                        Total(stringResource(R.string.history_wins), history.count(Outcome.WON), theme.accent, Modifier.weight(1f))
                        Total(stringResource(R.string.history_losses), history.count(Outcome.LOST), theme.ink, Modifier.weight(1f))
                        Total(stringResource(R.string.history_draws), history.count(Outcome.DRAW), theme.ink, Modifier.weight(1f))
                    }
                }
                items(records) { RecordRow(it) }
                item {
                    TextButton(stringResource(R.string.history_clear)) {
                        onTap()
                        asksToClear = true
                    }
                }
            }
        }
        if (asksToClear) {
            Card {
                CardTitle(stringResource(R.string.history_clear_title))
                CardNote(stringResource(R.string.history_clear_detail))
                PrimaryButton(stringResource(R.string.cancel), { onTap(); asksToClear = false }, fontSize = 20f)
                TextButton(stringResource(R.string.history_clear_confirm)) {
                    onTap()
                    history.clear()
                    records = history.records
                    asksToClear = false
                }
            }
        }
    }
}

@Composable
private fun Total(title: String, count: Int, color: Int, modifier: Modifier) {
    Column(
        modifier.semantics(mergeDescendants = true) {},
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp),
    ) {
        ThemedText(formatNumber(count), 28f, color)
        ThemedText(title, 14f, LocalTheme.current.soft, weight = Theme.TextWeight.BODY)
    }
}

@Composable
private fun RecordRow(record: DuelRecord) {
    val theme = LocalTheme.current
    val outcome = stringResource(
        when (record.outcome) {
            Outcome.WON -> R.string.history_won
            Outcome.LOST -> R.string.duel_lost
            else -> R.string.duel_draw
        },
    )
    val details = listOfNotNull(dateText(record.playedAt), endingText(record)?.let { stringResource(it) }).joinToString(" · ")
    val mine = formatNumber(record.myScore)
    val theirs = formatNumber(record.opponentScore)
    val label = stringResource(R.string.history_row_label, record.opponentName, outcome, mine, theirs, details)
    Row(
        Modifier
            .fillMaxWidth()
            .background(Color(theme.panel), RoundedCornerShape(minOf(theme.cardRadius, 18f).dp))
            .padding(horizontal = 16.dp, vertical = 12.dp)
            .clearAndSetSemantics { contentDescription = label },
        horizontalArrangement = Arrangement.spacedBy(12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
            ThemedText(record.opponentName, 18f, theme.ink, align = TextAlign.Start)
            ThemedText(details, 13f, theme.soft, weight = Theme.TextWeight.BODY, align = TextAlign.Start, maxLines = 2)
        }
        Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(3.dp)) {
            ThemedText(outcome, 15f, if (record.outcome == Outcome.WON) theme.accent else theme.soft)
            ThemedText("$mine – $theirs", 17f, theme.ink)
        }
    }
}

private fun endingText(record: DuelRecord): Int? = when (record.reason) {
    DuelResult.YOU_LEFT -> R.string.history_you_left
    "opponent_left" -> R.string.history_opponent_left
    "opponent_dropped" -> if (record.outcome == Outcome.LOST) R.string.history_you_dropped else R.string.history_opponent_dropped
    else -> null
}

private val turkish = Locale.forLanguageTag("tr")
private val clock = DateTimeFormatter.ofPattern("HH:mm", turkish)
private val fullDate = DateTimeFormatter.ofPattern("d MMM yyyy HH:mm", turkish)

/** "Bugün 17:20", "Dün 21:04", "3 Ara 2026 12:10". */
@Composable
private fun dateText(millis: Long): String {
    val time = Instant.ofEpochMilli(millis).atZone(ZoneId.systemDefault())
    val today = LocalDate.now()
    return when (time.toLocalDate()) {
        today -> stringResource(R.string.history_today, clock.format(time))
        today.minusDays(1) -> stringResource(R.string.history_yesterday, clock.format(time))
        else -> fullDate.format(time)
    }
}
