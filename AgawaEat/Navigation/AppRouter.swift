import SwiftUI

// ── Écran racine courant (équivalent des "start destinations" du NavGraph) ──────
enum RootScreen: Hashable {
    case splash
    case onboarding
    case profileSelection
    case clientHome
    case restaurantDashboard
    case deliveryDashboard
}

// ── Destinations empilables (équivalent des routes NavGraph) ─────────────────────
enum Route: Hashable {
    // Auth
    case login(userType: String)
    case register(userType: String)
    case forgotPassword
    // Client
    case restaurantDetail(id: String)
    case search
    case cart
    case clientOnboarding
    case checkout
    case orderTracking(orderId: String)
    case orderHistory
    case orderDetail(orderId: String)
    case favorites
    case clientProfile
    case loyalty
    case notifications
    case addresses
    // Restaurant
    case restaurantRegistration
    case menuManagement
    case addMenuItem(categoryId: String)
    case editMenuItem(itemId: String)
    case orderManagement
    case restaurantStatistics
    case liveStream
    case restaurantPromotions
    case restaurantProfile
    case withdrawal(userType: String)
    // Delivery
    case deliveryRegistration
    case activeDelivery(orderId: String)
    case deliveryEarnings
    case deliveryProfile
}

// ── Routeur global ──────────────────────────────────────────────────────────────
@MainActor
final class AppRouter: ObservableObject {
    @Published var root: RootScreen = .splash
    @Published var path = NavigationPath()

    func push(_ route: Route) { path.append(route) }
    func pop() { if !path.isEmpty { path.removeLast() } }
    func popToRoot() { path = NavigationPath() }

    /// Change de flux principal et réinitialise la pile (équivaut à popUpTo(0)).
    func setRoot(_ screen: RootScreen) {
        path = NavigationPath()
        root = screen
    }

    /// Destination de connexion par type d'utilisateur après auth.
    func goHome(for userType: String) {
        switch userType {
        case "RESTAURANT": setRoot(.restaurantDashboard)
        case "DELIVERY":   setRoot(.deliveryDashboard)
        default:           setRoot(.clientHome)
        }
    }
}
