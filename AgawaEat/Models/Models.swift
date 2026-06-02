import Foundation
import FirebaseFirestore

// ════════════════════════════════════════════════════════════════════════════
//  Modèles AGAWA EAT — port fidèle de Models.kt
//  Les enums sont String-backed pour rester compatibles avec Firestore
//  (Android stocke enum.name → on garde les mêmes rawValues).
// ════════════════════════════════════════════════════════════════════════════

// ── Enums ───────────────────────────────────────────────────────────────────────

enum UserType: String, Codable, CaseIterable { case CLIENT, RESTAURANT, DELIVERY, ADMIN }

enum VerificationStatus: String, Codable { case PENDING, VERIFIED, REJECTED }

enum OrderStatus: String, Codable, CaseIterable {
    case PENDING, CONFIRMED, PREPARING, READY, PICKED_UP
    case IN_DELIVERY, DELIVERED, CANCELLED, REFUNDED
}

enum PaymentStatus: String, Codable { case PENDING, PAID, FAILED, REFUNDED }

enum PaymentMethod: String, Codable, CaseIterable {
    case CARD, PAYPAL, APPLE_PAY, GOOGLE_PAY
    case ORANGE_MONEY, MTN_MONEY, WAVE, MOOV_MONEY
    case FREE_MONEY, AIRTEL_MONEY, MPESA, CASH
}

enum CuisineType: String, Codable, CaseIterable {
    case SENEGALAIS, IVOIRIEN, CAMEROUNAIS, CONGOLAIS, NIGERIEN
    case ETHIOPIEN, MALIEN, GHANEENS, GUADELOUPEEN, MARTINIQUAIS
    case HAITIEN, AFRO_LATINO_COLOMBIEN, AFRO_LATINO_BRESILIEN
    case AFRO_LATINO_DOMINICAIN, AFRO_LATINO_CUBAIN
    case STREET_FOOD, FUSION_AFRO, SOUL_FOOD, AUTRE

    /// Libellé lisible (ex: AFRO_LATINO_BRESILIEN → "AFRO LATINO BRESILIEN").
    var displayName: String { rawValue.replacingOccurrences(of: "_", with: " ") }
}

enum PromotionType: String, Codable { case PERCENTAGE, FIXED_AMOUNT, FREE_DELIVERY, BUY_ONE_GET_ONE }

enum SubscriptionTier: String, Codable { case FREE, STANDARD, PREMIUM }

enum VehicleType: String, Codable, CaseIterable { case BIKE, SCOOTER, CAR, ON_FOOT }

enum DriverStatus: String, Codable { case OFFLINE, AVAILABLE, ON_DELIVERY }

enum WithdrawalStatus: String, Codable { case PENDING, PROCESSING, COMPLETED, FAILED }

// ── User / Auth ─────────────────────────────────────────────────────────────────

struct UserAddress: Codable, Identifiable, Equatable, Hashable {
    var id: String = ""
    var label: String = ""            // "Maison", "Bureau", etc.
    var street: String = ""
    var city: String = ""
    var postalCode: String = ""
    var country: String = "France"
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var isDefault: Bool = false
}

struct User: Codable, Identifiable {
    @DocumentID var id: String?
    var email: String = ""
    var phone: String = ""
    var firstName: String = ""
    var lastName: String = ""
    var displayName: String = ""
    var profileImageUrl: String = ""
    var userType: UserType = .CLIENT
    var addresses: [UserAddress] = []
    var loyaltyPoints: Int = 0
    var loyaltyTier: String = "Bronze"   // Bronze, Silver, Gold, Platinum
    var favoriteRestaurantIds: [String] = []
    var isActive: Bool = true
    var fcmToken: String = ""
    var preferredLanguage: String = "fr"
    @ServerTimestamp var createdAt: Date?
    @ServerTimestamp var updatedAt: Date?
}

// ── Restaurant ──────────────────────────────────────────────────────────────────

struct DayHours: Codable, Equatable {
    var isOpen: Bool = true
    var openTime: String = "11:00"
    var closeTime: String = "22:00"
}

struct OpeningHours: Codable, Equatable {
    var monday = DayHours()
    var tuesday = DayHours()
    var wednesday = DayHours()
    var thursday = DayHours()
    var friday = DayHours()
    var saturday = DayHours()
    var sunday = DayHours()
}

struct RestaurantContact: Codable, Equatable {
    var phone: String = ""
    var email: String = ""
    var website: String = ""
    var instagramUrl: String = ""
    var tiktokUrl: String = ""
}

struct Restaurant: Codable, Identifiable {
    @DocumentID var id: String?
    var ownerId: String = ""
    var name: String = ""
    var description: String = ""
    var shortDescription: String = ""
    var cuisineTypes: [CuisineType] = []
    var logoUrl: String = ""
    var coverImageUrl: String = ""
    var galleryUrls: [String] = []
    var address = UserAddress()
    var contact = RestaurantContact()
    var openingHours = OpeningHours()
    var averageRating: Double = 0
    var totalReviews: Int = 0
    var averageDeliveryTime: Int = 30    // minutes
    var deliveryFee: Double = 2.5
    var minimumOrder: Double = 10.0
    var deliveryRadius: Double = 5.0     // km
    var isActive: Bool = true
    var isOpen: Bool = true
    var isVerified: Bool = false
    var isFeatured: Bool = false
    var subscriptionTier: SubscriptionTier = .FREE
    var commissionRate: Double = 0.12    // 12% par défaut (10-15%)
    var totalRevenue: Double = 0.0
    var pendingBalance: Double = 0.0
    var bankIban: String = ""
    var mobileMoneyNumber: String = ""
    var ownerIdDocumentUrl: String = ""
    var tags: [String] = []
    var specialties: [String] = []
    var isLiveNow: Bool = false
    @ServerTimestamp var createdAt: Date?
    @ServerTimestamp var updatedAt: Date?
}

// ── Menu ────────────────────────────────────────────────────────────────────────

struct MenuCategory: Codable, Identifiable {
    @DocumentID var id: String?
    var restaurantId: String = ""
    var name: String = ""
    var description: String = ""
    var imageUrl: String = ""
    var sortOrder: Int = 0
    var isActive: Bool = true
}

struct MenuItemOption: Codable, Identifiable, Equatable {
    var id: String = ""
    var name: String = ""
    var extraPrice: Double = 0.0
    var isAvailable: Bool = true
}

struct MenuItemOptionGroup: Codable, Identifiable, Equatable {
    var id: String = ""
    var name: String = ""
    var required: Bool = false
    var maxSelections: Int = 1
    var options: [MenuItemOption] = []
}

struct MenuItem: Codable, Identifiable {
    @DocumentID var id: String?
    var restaurantId: String = ""
    var categoryId: String = ""
    var name: String = ""
    var description: String = ""
    var price: Double = 0.0
    var discountedPrice: Double? = nil
    var imageUrl: String = ""
    var videoUrl: String = ""
    var optionGroups: [MenuItemOptionGroup] = []
    var allergens: [String] = []
    var calories: Int? = nil
    var isAvailable: Bool = true
    var isPopular: Bool = false
    var isNew: Bool = false
    var spicyLevel: Int = 0          // 0-3
    var preparationTime: Int = 15    // minutes
    var sortOrder: Int = 0
    @ServerTimestamp var createdAt: Date?
}

// ── Cart & Orders ───────────────────────────────────────────────────────────────

struct CartItemOption: Codable, Equatable, Hashable {
    var groupId: String = ""
    var groupName: String = ""
    var optionId: String = ""
    var optionName: String = ""
    var extraPrice: Double = 0.0
}

struct CartItem: Codable, Identifiable, Equatable {
    var id: String = ""
    var menuItemId: String = ""
    var restaurantId: String = ""
    var name: String = ""
    var imageUrl: String = ""
    var unitPrice: Double = 0.0
    var quantity: Int = 1
    var selectedOptions: [CartItemOption] = []
    var specialInstructions: String = ""

    /// Prix total ligne (unitaire + options) × quantité.
    var totalPrice: Double {
        (unitPrice + selectedOptions.reduce(0) { $0 + $1.extraPrice }) * Double(quantity)
    }
}

struct OrderTimeline: Codable {
    var status: OrderStatus = .PENDING
    var timestamp: Date = Date()
    var message: String = ""
}

struct Order: Codable, Identifiable {
    @DocumentID var id: String?
    var orderNumber: String = ""
    var clientId: String = ""
    var clientName: String = ""
    var clientPhone: String = ""
    var restaurantId: String = ""
    var restaurantName: String = ""
    var deliveryDriverId: String = ""
    var deliveryDriverName: String = ""
    var deliveryDriverPhone: String = ""
    var items: [CartItem] = []
    var deliveryAddress = UserAddress()
    var subtotal: Double = 0.0
    var deliveryFee: Double = 0.0
    var serviceFee: Double = 0.0     // Platform fee
    var discount: Double = 0.0
    var total: Double = 0.0
    var status: OrderStatus = .PENDING
    var paymentStatus: PaymentStatus = .PENDING
    var paymentMethod: PaymentMethod = .CARD
    var paymentIntentId: String = ""
    var specialInstructions: String = ""
    var estimatedDeliveryTime: Int = 45
    var timeline: [OrderTimeline] = []
    var restaurantLatitude: Double = 0.0
    var restaurantLongitude: Double = 0.0
    var driverLatitude: Double = 0.0
    var driverLongitude: Double = 0.0
    var promoCode: String = ""
    var loyaltyPointsEarned: Int = 0
    var loyaltyPointsUsed: Int = 0
    var reviewId: String = ""
    @ServerTimestamp var createdAt: Date?
    @ServerTimestamp var updatedAt: Date?
}

// ── Delivery Driver ─────────────────────────────────────────────────────────────

struct DeliveryDriver: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String = ""
    var firstName: String = ""
    var lastName: String = ""
    var phone: String = ""
    var profileImageUrl: String = ""
    var idDocumentUrl: String = ""
    var vehicleType: VehicleType = .BIKE
    var vehiclePlate: String = ""
    var status: DriverStatus = .OFFLINE
    var currentLatitude: Double = 0.0
    var currentLongitude: Double = 0.0
    var verificationStatus: VerificationStatus = .PENDING
    var subscriptionActive: Bool = false
    var subscriptionExpiryDate: Date? = nil
    var totalDeliveries: Int = 0
    var totalEarnings: Double = 0.0
    var pendingBalance: Double = 0.0
    var averageRating: Double = 0
    var bankIban: String = ""
    var mobileMoneyNumber: String = ""
    @ServerTimestamp var createdAt: Date?
}

// ── Reviews ─────────────────────────────────────────────────────────────────────

struct Review: Codable, Identifiable {
    @DocumentID var id: String?
    var orderId: String = ""
    var clientId: String = ""
    var clientName: String = ""
    var clientProfileUrl: String = ""
    var restaurantId: String = ""
    var driverRating: Double = 0
    var foodRating: Double = 0
    var deliveryRating: Double = 0
    var comment: String = ""
    var photoUrls: [String] = []
    var restaurantResponse: String = ""
    @ServerTimestamp var createdAt: Date?
}

// ── Promotions ──────────────────────────────────────────────────────────────────

struct Promotion: Codable, Identifiable {
    @DocumentID var id: String?
    var restaurantId: String = ""
    var code: String = ""
    var title: String = ""
    var description: String = ""
    var type: PromotionType = .PERCENTAGE
    var value: Double = 0.0
    var minimumOrder: Double = 0.0
    var maxUses: Int = 0
    var currentUses: Int = 0
    var isActive: Bool = true
    var startDate: Date = Date()
    var endDate: Date = Date()
}

// ── Loyalty ─────────────────────────────────────────────────────────────────────

struct LoyaltyTransaction: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String = ""
    var orderId: String = ""
    var points: Int = 0
    var type: String = "EARNED"   // EARNED, REDEEMED, EXPIRED, BONUS
    var description: String = ""
    @ServerTimestamp var createdAt: Date?
}

// ── Notifications ───────────────────────────────────────────────────────────────

struct AppNotification: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String = ""
    var title: String = ""
    var body: String = ""
    var type: String = ""
    var data: [String: String] = [:]
    var isRead: Bool = false
    var imageUrl: String = ""
    @ServerTimestamp var createdAt: Date?
}

// ── Live Streams ────────────────────────────────────────────────────────────────

struct LiveStream: Codable, Identifiable {
    @DocumentID var id: String?
    var restaurantId: String = ""
    var restaurantName: String = ""
    var restaurantLogoUrl: String = ""
    var title: String = ""
    var thumbnailUrl: String = ""
    var streamUrl: String = ""
    var viewerCount: Int = 0
    var isActive: Bool = true
    var likeCount: Int = 0
    @ServerTimestamp var startedAt: Date?
}

// ── Withdrawal ──────────────────────────────────────────────────────────────────

struct WithdrawalRequest: Codable, Identifiable {
    @DocumentID var id: String?
    var userId: String = ""
    var userType: UserType = .RESTAURANT
    var amount: Double = 0.0
    var method: PaymentMethod = .CARD
    var destinationDetails: String = ""
    var status: WithdrawalStatus = .PENDING
    var reference: String = ""
    var notes: String = ""
    @ServerTimestamp var createdAt: Date?
    @ServerTimestamp var processedAt: Date?
}

// ── Stats ───────────────────────────────────────────────────────────────────────

struct DashboardStats {
    var totalOrders: Int = 0
    var totalRevenue: Double = 0.0
    var todayOrders: Int = 0
    var todayRevenue: Double = 0.0
    var averageOrderValue: Double = 0.0
    var totalCustomers: Int = 0
    var newCustomersToday: Int = 0
    var popularItems: [MenuItem] = []
    var recentOrders: [Order] = []
}
