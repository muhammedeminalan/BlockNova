import SwiftUI

/// Yalnızca açılış animasyonu; ağ beklenmez.
struct LoadingView: View {
    let onFinish: () -> Void

    @Environment(\.theme) private var theme
    @State private var visibleBlocks = 0
    @State private var showsLaunchColor = true

    private static let blockCount = 7

    var body: some View {
        ZStack {
            BackdropView(theme: theme)

            VStack(spacing: 36) {
                GameLogo(size: 50)

                HStack(spacing: 6) {
                    ForEach(0..<Self.blockCount, id: \.self) { index in
                        BlockImage(theme: theme, color: index, side: 34)
                            .scaleEffect(index < visibleBlocks ? 1 : 0.01)
                            .opacity(index < visibleBlocks ? 1 : 0)
                    }
                }
            }
            .padding(.horizontal, 24)

            // iOS açılış ekranını uygulama çalışmadan çizer, seçilen temayı bilemez.
            // Aynı renkle başlayıp temaya geçmek ani renk değişimini önler.
            Color(.launchBackground)
                .ignoresSafeArea()
                .opacity(showsLaunchColor ? 1 : 0)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.3)) { showsLaunchColor = false } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Yükleniyor")
        .task {
            for count in 1...Self.blockCount {
                try? await Task.sleep(for: .milliseconds(130))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { visibleBlocks = count }
            }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            onFinish()
        }
    }
}

#Preview {
    LoadingView(onFinish: {})
}
