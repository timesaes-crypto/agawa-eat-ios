import Foundation
import FirebaseFirestore

// Port de OrderViewModel.kt
@MainActor
final class OrderViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var currentOrder: Order?
    @Published var orderHistory: [Order] = []
    @Published var activeOrders: [Order] = []
    @Published var orderPlaced = false
    @Published var orderId: String?
    // Paiement
    @Published var stripeClientSecret: String?   // → présenter le PaymentSheet
    @Published var mobileMoneyUrl: String?        // → ouvrir l'URL de paiement
    @Published var paymentMessage: String?
    @Published var error: String?

    private let orderRepo = OrderRepository.shared
    private let cart = CartRepository.shared
    private let paymentRepo = PaymentRepository.shared
    private var listeners: [ListenerRegistration] = []

    deinit { listeners.forEach { $0.remove() } }

    func loadClientOrders(_ clientId: String) {
        listeners.append(orderRepo.getClientOrders(clientId) { [weak self] orders in
            self?.orderHistory = orders.filter { [.DELIVERED, .CANCELLED].contains($0.status) }
            self?.activeOrders = orders.filter { ![.DELIVERED, .CANCELLED].contains($0.status) }
        })
    }

    func observeOrder(_ orderId: String) {
        listeners.append(orderRepo.getOrderById(orderId) { [weak self] order in
            self?.currentOrder = order
        })
    }

    func placeOrder(
        client: User, restaurant: Restaurant, deliveryAddress: UserAddress,
        items: [CartItem], paymentMethod: PaymentMethod,
        subtotal: Double, deliveryFee: Double, serviceFee: Double, discount: Double,
        promoCode: String = "", specialInstructions: String = "", mobileMoneyPhone: String = ""
    ) {
        Task {
            isLoading = true; error = nil
            let total = subtotal + deliveryFee + serviceFee - discount

            var order = Order()
            order.clientId = client.id ?? ""
            order.clientName = client.displayName
            order.clientPhone = client.phone
            order.restaurantId = restaurant.id ?? ""
            order.restaurantName = restaurant.name
            order.deliveryAddress = deliveryAddress
            order.items = items
            order.paymentMethod = paymentMethod
            order.subtotal = subtotal
            order.deliveryFee = deliveryFee
            order.serviceFee = serviceFee
            order.discount = discount
            order.total = total
            order.estimatedDeliveryTime = restaurant.averageDeliveryTime
            order.restaurantLatitude = restaurant.address.latitude
            order.restaurantLongitude = restaurant.address.longitude
            order.promoCode = promoCode
            order.specialInstructions = specialInstructions
            order.loyaltyPointsEarned = Int(subtotal * 10)   // 10 pts / €

            // 1. Créer la commande (paiement PENDING)
            let newOrderId: String
            switch await orderRepo.createOrder(order) {
            case .success(let id): newOrderId = id
            case .failure(let m): isLoading = false; error = m; return
            case .loading: return
            }
            orderId = newOrderId

            // 2. Déclencher le paiement selon la méthode
            switch paymentMethod {
            case .CASH:
                cart.clearCart()
                isLoading = false; orderPlaced = true
            case .CARD, .GOOGLE_PAY, .APPLE_PAY:
                switch await paymentRepo.createStripePaymentIntent(amount: total, orderId: newOrderId) {
                case .success(let intent): isLoading = false; stripeClientSecret = intent.clientSecret
                case .failure(let m): isLoading = false; error = m
                case .loading: break
                }
            case .ORANGE_MONEY, .WAVE, .MTN_MONEY, .MOOV_MONEY:
                switch await paymentRepo.initiateMobileMoneyPayment(
                    method: paymentMethod, phoneNumber: mobileMoneyPhone, amount: total, orderId: newOrderId
                ) {
                case .success(let mm):
                    isLoading = false
                    mobileMoneyUrl = mm.paymentUrl
                    paymentMessage = mm.paymentUrl == nil
                        ? "Confirmez le paiement sur votre téléphone (\(paymentMethod.rawValue))" : nil
                case .failure(let m): isLoading = false; error = m
                case .loading: break
                }
            default:
                // PAYPAL & autres → commande en attente de paiement
                cart.clearCart()
                isLoading = false; orderPlaced = true
            }
        }
    }

    /// Appelé après un paiement carte Stripe réussi.
    func onCardPaymentSuccess() {
        cart.clearCart()
        orderPlaced = true; stripeClientSecret = nil
    }

    /// Appelé après ouverture de l'URL Mobile Money (paiement en cours).
    func onMobileMoneyLaunched() {
        cart.clearCart()
        orderPlaced = true; mobileMoneyUrl = nil
    }

    func cancelOrder(_ orderId: String, reason: String) {
        Task { _ = await orderRepo.cancelOrder(orderId, reason) }
    }

    func resetOrderPlaced() {
        orderPlaced = false; stripeClientSecret = nil; mobileMoneyUrl = nil; paymentMessage = nil
    }
    func clearStripeSecret() { stripeClientSecret = nil }
    func clearError() { error = nil }
}
