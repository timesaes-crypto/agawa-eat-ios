import SwiftUI

// ── AGAWA EAT type scale ────────────────────────────────────────────────────────
// Port de KameatTypography.kt (Material3) vers des tokens SwiftUI Font.
// Police système (San Francisco) avec graisses premium.
enum KFont {
    static let displayLarge   = Font.system(size: 57, weight: .black,    design: .default)
    static let displayMedium  = Font.system(size: 45, weight: .heavy,    design: .default)
    static let displaySmall   = Font.system(size: 36, weight: .bold,     design: .default)

    static let headlineLarge  = Font.system(size: 32, weight: .bold,     design: .default)
    static let headlineMedium = Font.system(size: 28, weight: .semibold, design: .default)
    static let headlineSmall  = Font.system(size: 24, weight: .semibold, design: .default)

    static let titleLarge     = Font.system(size: 22, weight: .bold,     design: .default)
    static let titleMedium    = Font.system(size: 16, weight: .semibold, design: .default)
    static let titleSmall     = Font.system(size: 14, weight: .medium,   design: .default)

    static let bodyLarge      = Font.system(size: 16, weight: .regular,  design: .default)
    static let bodyMedium     = Font.system(size: 14, weight: .regular,  design: .default)
    static let bodySmall      = Font.system(size: 12, weight: .regular,  design: .default)

    static let labelLarge     = Font.system(size: 14, weight: .semibold, design: .default)
    static let labelMedium    = Font.system(size: 12, weight: .medium,   design: .default)
    static let labelSmall     = Font.system(size: 10, weight: .medium,   design: .default)
}

extension View {
    /// Applique police + couleur du token typographique (couleurs par défaut du thème).
    func kStyle(_ font: Font, _ color: Color = KameatColors.textPrimary) -> some View {
        self.font(font).foregroundColor(color)
    }
}
