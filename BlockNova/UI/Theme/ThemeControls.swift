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

/// `PrimaryButton` olamayan düğmeler (ShareLink) için ayrıca kullanılır.
struct PrimaryButtonStyle: ButtonStyle {
    let theme: Theme
    let fontSize: CGFloat

    private var height: CGFloat { fontSize * 2.7 }

    /// Alttaki kalınlık; basınca düğme bu kadar çöker.
    private var depth: CGFloat {
        switch theme.id {
        case .nova: 0
        case .jole: 7
        case .kristal: 5
        case .aslan, .kartal, .firtina: 6
        case .kanarya: 7
        }
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.font(fontSize))
            // Uzun fiyatlar tek satırda kalsın.
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 14)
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
        case .aslan:
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: colors(0xFFDC6A, 0xFDB913), startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.25)).frame(height: height * 0.42) }
                .clipShape(.rect(cornerRadius: 16))
        case .kartal:
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(colors: colors(0x36373E, 0x17171A), startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Color(\.accent, of: theme)).frame(height: 4).padding(.bottom, 3)
                }
        case .kanarya:
            Capsule()
                .fill(LinearGradient(colors: colors(0x2F5FD6, 0x12389C), startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .top) {
                    Capsule().fill(.white.opacity(0.22)).frame(height: height * 0.24).padding(.horizontal, 18).padding(.top, 6)
                }
        case .firtina:
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: colors(0xC4355E, 0x9C1B3F), startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .bottom) {
                    WaveShape().fill(Color(uiColor: UIColor(hex: 0x3FB4E8))).frame(height: height * 0.19)
                }
                .clipShape(.rect(cornerRadius: 20))
        }
    }

    @ViewBuilder
    private var base: some View {
        switch theme.id {
        case .nova: EmptyView()
        case .jole: RoundedRectangle(cornerRadius: height * 0.42).fill(Color(uiColor: UIColor(hex: 0xC92F55)))
        case .kristal: RoundedRectangle(cornerRadius: 10).fill(Color(uiColor: UIColor(hex: 0x6D4213)))
        case .aslan: RoundedRectangle(cornerRadius: 16).fill(Color(uiColor: UIColor(hex: 0x8A5A00)))
        case .kartal: RoundedRectangle(cornerRadius: 6).fill(.black)
        case .kanarya: Capsule().fill(Color(uiColor: UIColor(hex: 0x081A4C)))
        case .firtina: RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: UIColor(hex: 0x4B0A20)))
        }
    }

    private func colors(_ hexes: UInt32...) -> [Color] { hexes.map { Color(uiColor: UIColor(hex: $0)) } }
}

/// Fırtına düğmesinin altındaki su.
nonisolated private struct WaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            for x in stride(from: rect.minX, through: rect.maxX, by: 4) {
                path.addLine(to: CGPoint(x: x, y: rect.minY + 4 + sin(x / 16) * 4))
            }
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        }
    }
}

/// Skor hapı ve yuvarlak düğmelerin zemini.
nonisolated struct PanelShape: Shape {
    let theme: Theme

    func path(in rect: CGRect) -> Path {
        let isAngular = theme.id == .kristal || theme.id == .kartal
        let radius = isAngular ? 8 : min(rect.width, rect.height) / 2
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
        Color(\.veil, of: theme)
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
        Image(uiImage: TileArt.image(theme, color: color, side: side))
            .padding(-side * (TileArt.overflow - 1) / 2)
            .accessibilityHidden(true)
    }
}
