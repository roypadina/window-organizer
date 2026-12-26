import PadinaDesignSystem
import SwiftUI

/// The shared look (PadinaDesignSystem) with this app's one own colour: the teal of its icon.
enum AppLook {
    static let accent = PDAccent(light: 0x0F6E66, dark: 0x6FD8C4)
    static let theme = PDTheme(accent: accent)
}

extension View {
    /// On the root of a window: the package's parts and the system's controls in the app's accent.
    func appLook() -> some View { environment(\.pdTheme, AppLook.theme).tint(AppLook.theme.accent) }
}
