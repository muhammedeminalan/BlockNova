// Ana ekrandaki simge seçili temayı izler.

import UIKit

enum AppIcon {
    /// Asset kataloğundaki ad; nil varsayılan simgedir (Nova).
    static func alternateName(for theme: Theme) -> String? {
        switch theme.id {
        case .nova: nil
        case .jole: "AppIcon-Jole"
        case .kristal: "AppIcon-Kristal"
        case .aslan: "AppIcon-Aslan"
        case .kartal: "AppIcon-Kartal"
        case .kanarya: "AppIcon-Kanarya"
        case .firtina: "AppIcon-Firtina"
        }
    }

    /// iOS her değişiklikte uyarı gösterir; simge zaten doğruysa dokunulmaz.
    static func apply(_ theme: Theme) {
        let name = alternateName(for: theme)
        guard UIApplication.shared.supportsAlternateIcons, UIApplication.shared.alternateIconName != name else { return }
        UIApplication.shared.setAlternateIconName(name)
    }
}
