package com.eminalan.blocknova.services

import android.os.Handler
import android.os.Looper
import android.util.Log
import com.eminalan.blocknova.game.duel.DuelConnection
import com.eminalan.blocknova.game.duel.DuelConnector
import java.util.concurrent.TimeUnit
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener

/** Sunucuya WebSocket açar. OkHttp kendi iş parçacığında çalışır; olaylar ana iş parçacığına taşınır. */
class DuelSocket(private val url: String) : DuelConnector {
    private val main = Handler(Looper.getMainLooper())
    private val client = OkHttpClient.Builder()
        .connectTimeout(5, TimeUnit.SECONDS)
        // Sunucu da bizi yoklar; bu, ağ sessizce kesildiğinde telefonun da anlaması içindir.
        .pingInterval(5, TimeUnit.SECONDS)
        .build()

    override fun open(onOpen: () -> Unit, onMessage: (String) -> Unit, onClosed: () -> Unit): DuelConnection {
        val listener = object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                main.post(onOpen)
            }

            override fun onMessage(webSocket: WebSocket, text: String) {
                main.post { onMessage(text) }
            }

            override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                webSocket.close(NORMAL_CLOSURE, null)
            }

            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                main.post(onClosed)
            }

            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                Log.w("DuelSocket", "Bağlantı koptu: $t")
                main.post(onClosed)
            }
        }
        val socket = client.newWebSocket(Request.Builder().url(url).build(), listener)
        return object : DuelConnection {
            override fun send(text: String) {
                socket.send(text)
            }

            override fun close() {
                socket.close(NORMAL_CLOSURE, null)
            }
        }
    }

    private companion object {
        const val NORMAL_CLOSURE = 1000
    }
}
