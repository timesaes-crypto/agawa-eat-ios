import Foundation

// Port de Constants.kt
enum Constants {
    // Firestore collections
    static let collectionUsers = "users"
    static let collectionRestaurants = "restaurants"
    static let collectionOrders = "orders"
    static let collectionReviews = "reviews"
    static let collectionPromotions = "promotions"
    static let collectionDrivers = "drivers"
    static let collectionWithdrawals = "withdrawals"
    static let collectionNotifications = "notifications"
    static let collectionLiveStreams = "live_streams"
    static let collectionScrapingConfig = "scraping_config"

    // UserDefaults keys
    static let prefUserId = "user_id"
    static let prefUserType = "user_type"
    static let prefOnboardingCompleted = "onboarding_completed"
    static let prefLastCity = "last_city"
    static let prefLastLat = "last_lat"
    static let prefLastLng = "last_lng"

    // Maps
    static let defaultZoom: Double = 14
    static let deliverySearchRadiusKm: Double = 10

    // Business
    static let platformCommissionMin = 0.10
    static let platformCommissionMax = 0.15
    static let loyaltyPointsPerEuro = 10
    static let loyaltyBronzeMax = 499
    static let loyaltySilverMax = 1999
    static let loyaltyGoldMax = 4999

    // FCM topics
    static let topicAllUsers = "all_users"
    static let topicClients = "clients"
    static let topicRestaurants = "restaurants"
    static let topicDrivers = "drivers"

    // Deep links
    static let deepLinkOrder = "kameatfood://order"
    static let deepLinkRestaurant = "kameatfood://restaurant"

    // Défaut géographique (Paris) si pas de GPS
    static let defaultLatitude = 48.8566
    static let defaultLongitude = 2.3522
    static let defaultCity = "Paris"
}

// ── Formatage prix (fidèle à String.format("%.2f", x)+"€" côté Android) ──────────
extension Double {
    /// "12.50€"
    var asPrice: String { String(format: "%.2f€", self) }
    /// "12.5" → "12.5" sans symbole, 1 décimale (notes).
    var asRating: String { String(format: "%.1f", self) }
    /// "12.50"
    var asAmount: String { String(format: "%.2f", self) }
}
