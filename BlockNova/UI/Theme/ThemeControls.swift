// Temaya göre çizilen ortak SwiftUI parçaları.

import SwiftUI

struct GameLogo: View {
    @Environment(\.theme) private var theme
    var size: CGFloat = 46

    var body: some View {
        VStack(spacing: -size * 0.12) {
            Text("BLOCK")
                .font(theme.font(size))
                .foregroundStyle(Color(\.ink, of: theme))
            Text("NOVA")
                .font(theme.font(size * 1.22))
                .foregroundStyle(Color(\.accent, of: theme))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Block Nova")
        .accessibilityAddTraits(.isHeader)
    }
}

struct PrimaryButton: View {
    @Environment(\.theme) private var theme
    let title: String
    var fontSize: CGFloat = 25
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(PrimaryButtonStyle(theme: theme, fontSize: fontSize))
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let theme: Theme
    let fontSize: CGFloat

    private var height: CGFloat { fontSize * 2.7 }

    /// Alttaki kalınlık; basınca düğme bu kadar çöker.
    private var depth: CGFloat {
        switch theme.id {
        case .nova: 0
        case .jole: 7
        case .kristal: 5
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(fontSize))
            .foregroundStyle(Color(\.buttonInk, of: theme))
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background { face }
            .offset(y: configuration.isPressed ? depth * 0.7 : 0)
            .background { base.offset(y: depth) }
            .padding(.bottom, depth)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(.rect)
    }

    @ViewBuilder
    private var face: some View {
        switch theme.id {
        case .nova:
            Capsule()
                .fill(LinearGradient(colors: colors(0xFFD66B, 0xFF7A45, 0xFF4F86), startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: Color(uiColor: UIColor(hex: 0xFF7A45)).opacity(0.75), radius: 16)
        case .jole:
            RoundedRectangle(cornerRadius: height * 0.42)
                .fill(LinearGradient(colors: colors(0xFF8198, 0xFF5470), startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .top) {
                    Capsule().fill(.white.opacity(0.33)).frame(height: height * 0.26).padding(.horizontal, 16).padding(.top, 7)
                }
        case .kristal:
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: colors(0xFFE9B0, 0xD9A146, 0xFFE09A, 0xB97E2F), startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color(uiColor: UIColor(hex: 0x7A4A15)).opacity(0.47), lineWidth: 1.5)
                        .padding(5)
                }
        }
    }

    @ViewBuilder
    private var base: some View {
        switch theme.id {
        case .nova: EmptyView()
        case .jole: RoundedRectangle(cornerRadius: height * 0.42).fill(Color(uiColor: UIColor(hex: 0xC92F55)))
        case .kristal: RoundedRectangle(cornerRadius: 10).fill(Color(uiColor: UIColor(hex: 0x6D4213)))
        }
    }

    private func colors(_ hexes: UInt32...) -> [Color] { hexes.map { Color(uiColor: UIColor(hex: $0)) } }
}

/// Skor hapı ve yuvarlak düğmelerin zemini.
nonisolated struct PanelShape: Shape {
    let theme: Theme

    func path(in rect: CGRect) -> Path {
        let radius = theme.id == .kristal ? 8 : min(rect.width, rect.height) / 2
        return Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
    }
}

struct RecordPill: View {
    @Environment(\.theme) private var theme
    let score: Int
    var fontSize: CGFloat = 14

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .foregroundStyle(Color(\.accent, of: theme))
            Text(score, format: .number)
                .foregroundStyle(Color(\.ink, of: theme))
                .lineLimit(1)
        }
        .font(theme.font(fontSize))
        .padding(.horizontal, fontSize)
        .frame(height: fontSize * 1.2 + 20)
        .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("En yüksek skor \(score)")
    }
}

/// Oyunun üstüne açılan kartların arkasındaki karartma.
struct DimBackground: View {
    let theme: Theme

    var body: some View {
        (theme.isLight ? Color(red: 0.35, green: 0.27, blue: 0.67).opacity(0.5) : Color.black.opacity(0.7))
            .ignoresSafeArea()
    }
}

struct CardBackground: View {
    let theme: Theme

    var body: some View {
        RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
            .fill(LinearGradient(colors: theme.card.map { Color(uiColor: $0) }, startPoint: .top, endPoint: .bottom))
            .overlay {
                RoundedRectangle(cornerRadius: theme.cardRadius, style: .continuous)
                    .strokeBorder(Color(\.cardBorder, of: theme), lineWidth: theme.isLight ? 6 : 2)
            }
    }
}

/// Tema bloklarını SwiftUI içinde gösterir.
struct BlockImage: View {
    let theme: Theme
    let color: Int
    let side: CGFloat

    var body: some View {
        Image(uiImage: TileArt.image(theme, color: theme.palette[color], side: side))
            .padding(-side * (TileArt.overflow - 1) / 2)
            .accessibilityHidden(true)
    }
}
