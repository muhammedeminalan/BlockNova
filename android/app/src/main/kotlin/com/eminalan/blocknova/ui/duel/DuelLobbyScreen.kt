// Oyundan önceki ekranlar: ad, oda kurma, koda katılma ve arkadaşı bekleme.

package com.eminalan.blocknova.ui.duel

import android.content.Intent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.eminalan.blocknova.R
import com.eminalan.blocknova.game.duel.DuelMatch
import com.eminalan.blocknova.game.duel.RoomCode
import com.eminalan.blocknova.ui.theme.BackdropView
import com.eminalan.blocknova.ui.theme.IconButton
import com.eminalan.blocknova.ui.theme.LocalTheme
import com.eminalan.blocknova.ui.theme.PrimaryButton
import com.eminalan.blocknova.ui.theme.Theme
import com.eminalan.blocknova.ui.theme.ThemedText

private const val MAX_NAME_LENGTH = 20

@Composable
fun DuelLobbyScreen(model: DuelScreenModel, onOpenHistory: () -> Unit, onClose: () -> Unit) {
    val theme = LocalTheme.current
    val focus = LocalFocusManager.current

    Box(Modifier.fillMaxSize()) {
        BackdropView(theme)
        Column(
            Modifier.fillMaxSize().safeDrawingPadding().verticalScroll(rememberScrollState()).padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ThemedText(stringResource(R.string.duel), 32f, theme.ink, Modifier.semantics { heading() })
                Spacer(Modifier.weight(1f))
                Box(
                    Modifier
                        .background(Color(theme.panel), theme.panelShape)
                        .clickable(
                            remember { MutableInteractionSource() }, indication = null, role = Role.Button, onClick = onOpenHistory,
                        )
                        .height(44.dp)
                        .padding(horizontal = 16.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    ThemedText(stringResource(R.string.history), 15f, theme.ink, weight = Theme.TextWeight.BODY)
                }
                IconButton(R.drawable.ic_close, stringResource(R.string.close), onClose, diameter = 44.dp)
            }
            ThemedText(
                stringResource(R.string.duel_intro), 15f, theme.soft, weight = Theme.TextWeight.BODY,
                align = TextAlign.Start, maxLines = 3,
            )

            FieldTitle(stringResource(R.string.your_name))
            var name by remember { mutableStateOf(model.playerName) }
            Field(
                name,
                onChange = {
                    name = it.take(MAX_NAME_LENGTH)
                    model.playerName = name
                },
                label = stringResource(R.string.your_name),
                hint = stringResource(R.string.name_hint),
                fontSize = 18f,
                keyboard = KeyboardOptions(capitalization = KeyboardCapitalization.Words, imeAction = ImeAction.Done),
            )

            PrimaryButton(
                stringResource(R.string.create_room),
                onClick = {
                    focus.clearFocus()
                    model.createRoom()
                },
                modifier = Modifier.padding(top = 10.dp),
                fontSize = 21f,
            )

            FieldTitle(stringResource(R.string.join_with_code))
            Field(
                model.typedCode,
                onChange = {
                    val typed = RoomCode.clean(it)
                    val isNew = typed != model.typedCode
                    model.typedCode = typed
                    model.lobbyError = null
                    // Kodu girmek kabul etmektir: son harfte kendiliğinden odaya girilir.
                    if (isNew && typed.length == RoomCode.LENGTH) {
                        focus.clearFocus()
                        model.joinRoom(typed)
                    }
                },
                label = stringResource(R.string.join_with_code),
                hint = "ABC234",
                fontSize = 30f,
                keyboard = KeyboardOptions(
                    capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false,
                    keyboardType = KeyboardType.Password, imeAction = ImeAction.Done,
                ),
                letterSpacing = 8f,
            )
            model.lobbyError?.let {
                ThemedText(
                    stringResource(lobbyErrorText(it)), 16f, theme.accent,
                    Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite }, maxLines = 3,
                )
            }
        }
    }
}

private fun lobbyErrorText(reason: String): Int = when (reason) {
    "room_not_found" -> R.string.error_room_not_found
    "room_full" -> R.string.error_room_full
    "expired" -> R.string.error_expired
    "opponent_left" -> R.string.error_owner_left
    "upgrade_required" -> R.string.error_upgrade
    "server_restarting", "server_full" -> R.string.error_server_busy
    "rate_limited" -> R.string.error_rate_limited
    else -> R.string.error_unreachable
}

@Composable
private fun FieldTitle(text: String) {
    ThemedText(text, 16f, LocalTheme.current.ink, Modifier.padding(top = 10.dp))
}

@Composable
private fun Field(
    value: String,
    onChange: (String) -> Unit,
    label: String,
    hint: String,
    fontSize: Float,
    keyboard: KeyboardOptions,
    letterSpacing: Float = 0f,
) {
    val theme = LocalTheme.current
    val focus = LocalFocusManager.current
    val style = TextStyle(
        color = Color(theme.ink), fontSize = fontSize.sp, letterSpacing = letterSpacing.sp, textAlign = TextAlign.Center,
        fontFamily = remember(theme) { FontFamily(theme.typeface(Theme.TextWeight.DISPLAY)) },
    )
    BasicTextField(
        value, onChange,
        Modifier.fillMaxWidth().semantics { contentDescription = label },
        singleLine = true,
        textStyle = style,
        keyboardOptions = keyboard,
        keyboardActions = KeyboardActions(onDone = { focus.clearFocus() }),
        cursorBrush = SolidColor(Color(theme.accent)),
        decorationBox = { field ->
            Box(
                Modifier
                    .fillMaxWidth()
                    .background(Color(theme.panel), RoundedCornerShape(minOf(theme.cardRadius, 18f).dp))
                    .heightIn(min = 56.dp)
                    .padding(horizontal = 16.dp, vertical = 10.dp),
                contentAlignment = Alignment.Center,
            ) {
                if (value.isEmpty()) {
                    androidx.compose.foundation.text.BasicText(
                        hint, Modifier.clearAndSetSemantics {}, style.copy(color = Color(theme.soft).copy(alpha = 0.45f)),
                    )
                }
                field()
            }
        },
    )
}

/** Oda kuruldu ya da odaya giriliyor. */
@Composable
fun DuelWaitingScreen(state: DuelState, onCancel: () -> Unit) {
    val theme = LocalTheme.current
    val context = LocalContext.current
    val showsCode = !state.isJoining && state.phase == DuelMatch.Phase.Waiting
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        BackdropView(theme)
        Column(
            Modifier.safeDrawingPadding().padding(24.dp).widthIn(max = 340.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp),
        ) {
            if (showsCode) {
                ThemedText(stringResource(R.string.room_code), 18f, theme.soft, weight = Theme.TextWeight.BODY)
                val spoken = state.code.toList().joinToString(" ")
                Box(
                    Modifier
                        .fillMaxWidth()
                        .background(Color(theme.panel), RoundedCornerShape(minOf(theme.cardRadius, 24f).dp))
                        .padding(vertical = 22.dp)
                        .clearAndSetSemantics { contentDescription = spoken },
                    contentAlignment = Alignment.Center,
                ) {
                    ThemedText(spoken, 38f, theme.accent)
                }
                ThemedText(
                    stringResource(R.string.waiting_hint), 15f, theme.soft, weight = Theme.TextWeight.BODY, maxLines = 4,
                )
                val message = stringResource(R.string.share_message, state.code)
                PrimaryButton(
                    stringResource(R.string.share_code),
                    onClick = {
                        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, message)
                        context.startActivity(Intent.createChooser(send, null))
                    },
                    fontSize = 21f,
                )
            } else {
                val title = when {
                    // Odaya girildi ama kuran kişi henüz ekranda değil; büyük olasılıkla kodu gönderdiği uygulamada.
                    state.phase == DuelMatch.Phase.Waiting && !state.isOpponentConnected && state.opponentName.isNotEmpty() ->
                        stringResource(R.string.waiting_for_owner, state.opponentName)
                    state.isJoining -> stringResource(R.string.joining_room)
                    else -> stringResource(R.string.creating_room)
                }
                ThemedText(title, 22f, theme.ink, maxLines = 3)
            }
            if (!state.isConnected) {
                ThemedText(stringResource(R.string.connecting), 15f, theme.accent, weight = Theme.TextWeight.BODY, maxLines = 3)
            }
            TextButton(stringResource(R.string.cancel), onCancel)
        }
    }
}
