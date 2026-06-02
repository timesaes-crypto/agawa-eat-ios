import SwiftUI

// ── AGAWA EAT Brand Colors ─────────────────────────────────────────────────────
// Port fidèle de KameatColors.kt — premium noir & or, accents africains.
enum KameatColors {
    // Backgrounds
    static let background      = Color(hex: 0x0A0A0A)
    static let surface         = Color(hex: 0x141414)
    static let surfaceVariant  = Color(hex: 0x1E1E1E)
    static let card            = Color(hex: 0x1A1A1A)
    static let cardElevated    = Color(hex: 0x222222)

    // Gold Palette (premium brand identity)
    static let gold            = Color(hex: 0xD4AF37)
    static let goldLight       = Color(hex: 0xE8C84A)
    static let goldDark        = Color(hex: 0xB8960E)
    static let goldSubtle      = Color(hex: 0xD4AF37, alpha: 0.20)
    static let goldBorder      = Color(hex: 0xD4AF37, alpha: 0.40)

    // Accent Copper/Bronze
    static let copper          = Color(hex: 0xB87333)
    static let bronze          = Color(hex: 0x8C5A2B)

    // Text
    static let textPrimary     = Color(hex: 0xF5F5F5)
    static let textSecondary   = Color(hex: 0xB0A090)
    static let textTertiary    = Color(hex: 0x706050)
    static let textOnGold      = Color(hex: 0x0A0A0A)

    // Semantic Colors
    static let success         = Color(hex: 0x2ECC71)
    static let successSubtle   = Color(hex: 0x2ECC71, alpha: 0.20)
    static let warning         = Color(hex: 0xE67E22)
    static let warningSubtle   = Color(hex: 0xE67E22, alpha: 0.20)
    static let error           = Color(hex: 0xE74C3C)
    static let errorSubtle     = Color(hex: 0xE74C3C, alpha: 0.20)
    static let info            = Color(hex: 0x3498DB)

    // Overlays
    static let overlay         = Color(hex: 0x000000, alpha: 0.80)
    static let overlayLight    = Color(hex: 0x000000, alpha: 0.50)
    static let scrim           = Color(hex: 0x000000, alpha: 0.60)

    // Status colors
    static let online          = Color(hex: 0x27AE60)
    static let busy            = Color(hex: 0xE67E22)
    static let offline         = Color(hex: 0x7F8C8D)

    // African-inspired palette accents
    static let africanRed      = Color(hex: 0xB22222)
    static let africanOrange   = Color(hex: 0xD2691E)
    static let africanGreen    = Color(hex: 0x228B22)
    static let africanYellow   = Color(hex: 0xDAA520)

    // Gradients
    static let goldGradientStart = Color(hex: 0xD4AF37)
    static let goldGradientEnd   = Color(hex: 0x8B6914)

    // Dividers
    static let divider         = Color(hex: 0x2A2A2A)
    static let dividerSubtle   = Color(hex: 0x1E1E1E)
}

// ── Gradients réutilisables ─────────────────────────────────────────────────────
extension LinearGradient {
    /// Dégradé or (boutons premium).
    static let gold = LinearGradient(
        colors: [KameatColors.goldLight, KameatColors.gold, KameatColors.goldDark],
        startPoint: .leading, endPoint: .trailing
    )
    /// Voile sombre bas → haut (sur les visuels restaurant).
    static let darkScrim = LinearGradient(
        colors: [.clear, Color(hex: 0x000000, alpha: 0.90)],
        startPoint: .top, endPoint: .bottom
    )
}

// ── Color(hex:) helper ──────────────────────────────────────────────────────────
extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
