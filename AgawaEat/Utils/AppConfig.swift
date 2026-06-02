import UIKit

// Clés et configuration runtime (équivaut aux BuildConfig / manifestPlaceholders Android).
enum AppConfig {
    /// Clé publique Stripe — ⚠️ remplacez par votre vraie clé (pk_live_… en prod).
    static let stripePublishableKey = "pk_test_YOUR_STRIPE_KEY"
}

// Helper : récupérer le view controller au premier plan (pour présenter Stripe).
extension UIApplication {
    var topViewController: UIViewController? {
        guard let scene = connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return nil }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        return top
    }
}
