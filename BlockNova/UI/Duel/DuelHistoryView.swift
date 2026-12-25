// Geçmiş düellolar: toplamlar ve maç listesi. Game Center ve oda kodlu düellolar birliktedir.

import SwiftUI

struct DuelHistoryView: View {
    let history: DuelHistoryStore

    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    @State private var asksToClear = false

    var body: some View {
        ScrollView {
            // Lazy: 500 satır birden çizilmesin.
            LazyVStack(spacing: 10) {
                header
                if history.records.isEmpty {
                    Text("Henüz düello yok. Bitirdiğin maçlar burada görünür.")
                        .font(theme.font(16, .body))
                        .foregroundStyle(Color(\.soft, of: theme))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 50)
                } else {
                    totals
                    ForEach(history.records) { DuelHistoryRow(record: $0) }
                    DuelTextButton(title: "Geçmişi sil") { asksToClear = true }
                        .padding(.top, 8)
                }
            }
            .foregroundStyle(Color(\.ink, of: theme))
            .padding(20)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground { ThemeGradient(theme: theme) }
        .alert("Geçmiş silinsin mi?", isPresented: $asksToClear) {
            Button("Sil", role: .destructive, action: history.clear)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Bütün maçlar bu telefondan silinir. Geri alınamaz.")
        }
    }

    private var header: some View {
        HStack {
            Text("Düello Geçmişi")
                .font(theme.font(28))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                TapFeedback.play()
                dismiss()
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

    private var totals: some View {
        HStack {
            total("Galibiyet", .won)
            total("Yenilgi", .lost)
            total("Berabere", .draw)
        }
        .padding(.vertical, 10)
    }

    private func total(_ title: String, _ outcome: DuelRecord.Outcome) -> some View {
        VStack(spacing: 2) {
            Text(history.count(outcome), format: .number)
                .font(theme.font(28))
                .foregroundStyle(Color(outcome == .won ? \.accent : \.ink, of: theme))
            Text(title)
                .font(theme.font(14, .body))
                .foregroundStyle(Color(\.soft, of: theme))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct DuelHistoryRow: View {
    let record: DuelRecord
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(record.opponentName)
                    .font(theme.font(18))
                Text(details)
                    .font(theme.font(13, .body))
                    .foregroundStyle(Color(\.soft, of: theme))
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                Text(outcomeText)
                    .font(theme.font(15))
                    .foregroundStyle(Color(record.outcome == .won ? \.accent : \.soft, of: theme))
                Text("\(record.myScore) – \(record.opponentScore)")
                    .font(theme.font(17))
                    .accessibilityLabel("Sen \(record.myScore), rakip \(record.opponentScore)")
            }
            .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(\.panel, of: theme), in: .rect(cornerRadius: min(theme.cardRadius, 18)))
        .accessibilityElement(children: .combine)
    }

    private var outcomeText: String {
        switch record.outcome {
        case .won: "Kazandın"
        case .lost: "Kaybettin"
        case .draw: "Berabere"
        }
    }

    private var details: String {
        [Self.dates.string(from: record.date), ending].compactMap(\.self).joined(separator: " · ")
    }

    private var ending: String? {
        switch (record.reason, record.outcome) {
        case (RoomResult.youLeft, _): "Maçtan çıktın"
        case ("opponent_left", _): "Rakip çıktı"
        case ("opponent_dropped", .lost): "Bağlantın koptu"
        case ("opponent_dropped", _): "Rakip koptu"
        default: nil
        }
    }

    /// "Bugün 17:20", "Dün 21:04", "3 Ara 2026 12:10". Uygulama yalnızca Türkçedir.
    private static let dates: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
}

#if DEBUG
#Preview("Dolu") {
    let history = DuelHistoryStore(defaults: UserDefaults(suiteName: "preview")!)
    history.clear()
    history.add(RoomResult(outcome: .won, myScore: 1850, opponentScore: 55, reason: "score"), against: "Efe")
    history.add(RoomResult(outcome: .lost, myScore: 2260, opponentScore: 5760, reason: RoomResult.youLeft), against: "Ada")
    return DuelHistoryView(history: history)
}
#endif
