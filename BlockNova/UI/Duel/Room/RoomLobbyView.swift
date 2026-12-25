// Oyundan önceki ekranlar: ad, oda kurma, koda katılma ve arkadaşı bekleme.

import SwiftUI

struct RoomLobbyView: View {
    let model: RoomDuelModel
    let onClose: () -> Void

    @Environment(\.theme) private var theme
    @FocusState private var isTyping: Bool
    @State private var showsHistory = false

    var body: some View {
        ZStack {
            BackdropView(theme: theme)
            ScrollView {
                VStack(spacing: 14) {
                    header
                    Text("Aynı parçalar, 2 dakika. En çok puanı toplayan kazanır. Arkadaşın iPhone ya da Android kullanabilir.")
                        .font(theme.font(15, .body))
                        .foregroundStyle(Color(\.soft, of: theme))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    fieldTitle("Adın")
                    nameField

                    PrimaryButton(title: "Oda kur", fontSize: 21) {
                        TapFeedback.play(.medium)
                        isTyping = false
                        model.createRoom()
                    }
                    .padding(.top, 10)

                    fieldTitle("Koda katıl")
                    codeField

                    if let error = model.lobbyError {
                        Text(Self.errorText(error))
                            .font(theme.font(16))
                            .foregroundStyle(Color(\.accent, of: theme))
                            .multilineTextAlignment(.center)
                        if model.typedCode.count == RoomCode.length {
                            DuelTextButton(title: "Yeniden dene", action: model.joinTypedRoom)
                        }
                    }
                }
                .foregroundStyle(Color(\.ink, of: theme))
                .padding(20)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .sheet(isPresented: $showsHistory) { DuelHistoryView(history: model.history) }
        .onChange(of: model.lobbyError, initial: true) { _, error in
            if let error { AccessibilityNotification.Announcement(Self.errorText(error)).post() }
        }
    }

    private var header: some View {
        HStack {
            Text("Kodla Düello")
                .font(theme.font(30))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                TapFeedback.play()
                isTyping = false
                showsHistory = true
            } label: {
                Text("Geçmiş")
                    .font(theme.font(15, .body))
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Düello geçmişi")
            Button {
                TapFeedback.play()
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Kapat")
        }
    }

    private var nameField: some View {
        TextField("Adın", text: Binding { model.playerName } set: { model.playerName = $0 }, prompt: prompt("Oyuncu"))
            .textInputAutocapitalization(.words)
            .accessibilityLabel("Adın")
            .modifier(RoomFieldStyle(size: 18, isTyping: $isTyping))
    }

    private var codeField: some View {
        TextField("Oda kodu", text: Binding { model.typedCode } set: { type($0) }, prompt: prompt("ABC234"))
            .textInputAutocapitalization(.characters)
            .keyboardType(.asciiCapable)
            .kerning(6)
            .accessibilityLabel("Oda kodu")
            .modifier(RoomFieldStyle(size: 30, isTyping: $isTyping))
    }

    private func type(_ text: String) {
        model.type(text)
        if model.match != nil { isTyping = false }
    }

    private func prompt(_ text: String) -> Text {
        Text(text).foregroundStyle(Color(\.soft, of: theme).opacity(0.45))
    }

    private func fieldTitle(_ text: String) -> some View {
        Text(text)
            .font(theme.font(16))
            .padding(.top, 10)
            .accessibilityHidden(true)
    }

    static func errorText(_ reason: String) -> String {
        switch reason {
        case "room_not_found": "Bu kodla oda yok. Kodu kontrol et."
        case "room_full": "Oda dolu. Arkadaşından yeni kod iste."
        case "expired": "Odanın süresi doldu. Yeni oda kur."
        case "opponent_left": "Rakip odadan çıktı."
        case "upgrade_required": "Uygulamanın yeni sürümü gerekiyor."
        case "server_restarting", "server_full": "Sunucu şu an meşgul. Birkaç dakika sonra dene."
        case "rate_limited": "Çok fazla deneme. Bir dakika bekle."
        default: "Sunucuya ulaşılamadı. İnterneti kontrol et."
        }
    }
}

private struct RoomFieldStyle: ViewModifier {
    let size: CGFloat
    var isTyping: FocusState<Bool>.Binding
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .font(theme.font(size))
            .foregroundStyle(Color(\.ink, of: theme))
            .tint(Color(\.accent, of: theme))
            .multilineTextAlignment(.center)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .focused(isTyping)
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color(\.panel, of: theme), in: .rect(cornerRadius: min(theme.cardRadius, 18)))
    }
}

/// Oda kuruldu ya da odaya giriliyor.
struct RoomWaitingView: View {
    let match: RoomMatch
    let onCancel: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            BackdropView(theme: theme)
            VStack(spacing: 20) {
                if match.phase == .waiting, !match.isJoining {
                    invitation
                } else {
                    ProgressView().controlSize(.large).tint(Color(\.accent, of: theme))
                    Text(title)
                        .font(theme.font(22))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                }
                if !match.isConnected {
                    Text("Sunucuya bağlanılıyor…\nİlk bağlantı bir dakika sürebilir.")
                        .font(theme.font(15, .body))
                        .foregroundStyle(Color(\.accent, of: theme))
                        .multilineTextAlignment(.center)
                }
                DuelTextButton(title: "Vazgeç", action: onCancel)
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .frame(maxWidth: 340)
            .padding(24)
        }
    }

    @ViewBuilder
    private var invitation: some View {
        Text("Oda kodu")
            .font(theme.font(18, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .accessibilityHidden(true)
        Text(match.code)
            .font(theme.font(38))
            .kerning(8)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .foregroundStyle(Color(\.accent, of: theme))
            .textSelection(.enabled)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background(Color(\.panel, of: theme), in: .rect(cornerRadius: min(theme.cardRadius, 24)))
            // Ekran okuyucu kodu kelime gibi okumasın.
            .accessibilityLabel("Oda kodu: " + match.code.map(String.init).joined(separator: " "))
        Text("Kodu arkadaşına gönder. Girdiği anda maç başlar. Kod 10 dakika geçerli.")
            .font(theme.font(15, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .multilineTextAlignment(.center)
        ShareLink(item: "Block Nova'da düelloya gel! Oda kodu: \(match.code)") { Text("Kodu gönder") }
            .buttonStyle(PrimaryButtonStyle(theme: theme, fontSize: 21))
    }

    private var title: String {
        // Odaya girildi ama kuran kişi henüz ekranda değil; büyük olasılıkla kodu gönderdiği uygulamada.
        if match.phase == .waiting, !match.isOpponentConnected, !match.opponentName.isEmpty {
            return "Odadasın. \(match.opponentName) oyuna dönünce maç başlayacak."
        }
        return match.isJoining ? "Odaya giriliyor" : "Oda kuruluyor"
    }
}
