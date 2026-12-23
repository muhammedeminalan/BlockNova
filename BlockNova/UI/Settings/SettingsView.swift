import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsManager
    let onClose: () -> Void
    /// Yalnızca oyun içinden açıldığında verilir.
    var onReturnToHome: (() -> Void)?

    private var theme: Theme { settings.theme }

    var body: some View {
        ZStack {
            BackdropView(theme: theme)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    Text("Tema")
                        .font(theme.font(18))
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Theme.all) { option in
                        ThemeCard(option: option, isSelected: option == theme, current: theme) { select(option) }
                    }

                    Text("Ses ve titreşim")
                        .font(theme.font(18))
                        .padding(.top, 6)
                        .accessibilityAddTraits(.isHeader)
                    toggles

                    if let onReturnToHome {
                        PrimaryButton(title: "Ana Menüye Dön", fontSize: 18) {
                            TapFeedback.play(.medium)
                            onReturnToHome()
                        }
                        .padding(.top, 8)
                    }
                }
                .foregroundStyle(Color(\.ink, of: theme))
                .padding(20)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .environment(\.theme, theme)
    }

    private var header: some View {
        HStack {
            Text("Ayarlar")
                .font(theme.font(32))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                TapFeedback.play()
                onClose()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(Color(\.panel, of: theme), in: PanelShape(theme: theme))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Kapat")
        }
    }

    private var toggles: some View {
        VStack(spacing: 14) {
            Toggle("Müzik", isOn: $settings.isMusicEnabled)
            Toggle("Ses efektleri", isOn: $settings.isSoundEnabled)
            Toggle("Titreşim", isOn: $settings.isHapticEnabled)
        }
        .font(theme.font(16, .body))
        .tint(Color(\.accent, of: theme))
        .padding(16)
        .background(Color(\.panel, of: theme), in: .rect(cornerRadius: min(theme.cardRadius, 20)))
        .onChange(of: settings.isMusicEnabled) { TapFeedback.play() }
        .onChange(of: settings.isSoundEnabled) { TapFeedback.play() }
        .onChange(of: settings.isHapticEnabled) { TapFeedback.play() }
    }

    private func select(_ option: Theme) {
        guard option != theme else { return }
        settings.theme = option
        // Tıklama yeni temanın sesiyle duyulsun.
        SoundPlayer.shared.use(option)
        TapFeedback.play(.medium)
    }
}

/// Seçeneği kendi renkleri, yazı tipi ve bloklarıyla gösterir.
private struct ThemeCard: View {
    let option: Theme
    let isSelected: Bool
    /// Seçili çerçeve, ekranın o anki zemininde görünür kalmalı.
    let current: Theme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(option.name)
                        .font(option.font(20))
                        .foregroundStyle(Color(\.ink, of: option))
                    Text(option.tagline)
                        .font(option.font(12, .body))
                        .foregroundStyle(Color(\.soft, of: option))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                HStack(spacing: 3) {
                    ForEach([0, 2, 4], id: \.self) { BlockImage(theme: option, color: $0, side: 32) }
                }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color(\.accent, of: option))
            }
            .padding(.horizontal, 16)
            .frame(height: 84)
            .background(
                LinearGradient(colors: option.background.map { Color(uiColor: $0) }, startPoint: .top, endPoint: .bottom),
                in: .rect(cornerRadius: 20)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(Color(\.ink, of: current).opacity(isSelected ? 1 : 0.2), lineWidth: isSelected ? 3 : 1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(option.name) teması")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    SettingsView(settings: .shared, onClose: {})
}
