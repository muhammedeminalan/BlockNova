// İki düellonun (Game Center ve oda kodlu) ortak kart parçaları.

import SwiftUI

struct DuelCard<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        ZStack {
            DimBackground(theme: theme)
            VStack(spacing: 18) { content }
                .foregroundStyle(Color(\.ink, of: theme))
                .padding(.horizontal, 28)
                .padding(.vertical, 26)
                .frame(maxWidth: 330)
                .background { CardBackground(theme: theme) }
                .padding(.horizontal, 24)
        }
        .transition(.opacity)
    }
}

struct DuelCardTitle: View {
    let text: String
    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(theme.font(21))
            .multilineTextAlignment(.center)
            .accessibilityAddTraits(.isHeader)
    }
}

struct DuelCardNote: View {
    let text: String
    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(theme.font(15, .body))
            .foregroundStyle(Color(\.soft, of: theme))
            .multilineTextAlignment(.center)
    }
}

/// Zemini olmayan ikinci düğme.
struct DuelTextButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.font(15, .body))
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

struct DuelCountdownNumber: View {
    let seconds: Int
    @Environment(\.theme) private var theme

    var body: some View {
        Text(seconds, format: .number)
            .font(theme.font(120))
            .foregroundStyle(Color(\.accent, of: theme))
            .shadow(color: .black.opacity(0.5), radius: 12)
            .id(seconds)
            .transition(.scale(scale: 1.6).combined(with: .opacity))
            .allowsHitTesting(false)
    }
}

struct DuelScoreRow: View {
    let myScore: Int
    let opponentName: String
    let opponentScore: Int
    @Environment(\.theme) private var theme

    var body: some View {
        HStack(alignment: .top) {
            column("Sen", myScore)
            column(opponentName, opponentScore)
        }
    }

    private func column(_ name: String, _ score: Int) -> some View {
        VStack(spacing: 4) {
            Text(name)
                .font(theme.font(15, .body))
                .foregroundStyle(Color(\.soft, of: theme))
                .lineLimit(1)
            Text(score, format: .number)
                .font(theme.font(28))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
