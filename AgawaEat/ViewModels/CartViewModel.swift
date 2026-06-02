import Foundation
import Combine
import FirebaseFirestore

// Port de CartViewModel.kt
@MainActor
final class CartViewModel: ObservableObject {
    @Published var items: [CartItem] = []
    @Published var restaurant: Restaurant?
    @Published var appliedPromo: Promotion?
    @Published var subtotal: Double = 0
    @Published var deliveryFee: Double = 0
    @Published var serviceFee: Double = 0
    @Published var discount: Double = 0
    @Published var total: Double = 0
    @Published var showRestaurantConflictDialog = false
    @Published var pendingItem: CartItem?
    @Published var itemCount: Int = 0

    private let cart = CartRepository.shared
    private let restaurantRepo = RestaurantRepository.shared
    private var cancellables = Set<AnyCancellable>()
    private var restaurantListener: ListenerRegistration?

    init() {
        cart.$cartItems
            .receive(on: RunLoop.main)
            .sink { [weak self] items in self?.recompute(items: items) }
            .store(in: &cancellables)

        cart.$appliedPromo
            .receive(on: RunLoop.main)
            .sink { [weak self] promo in
                guard let self else { return }
                self.appliedPromo = promo
                self.recompute(items: self.items)
            }
            .store(in: &cancellables)

        cart.$activeRestaurantId
            .receive(on: RunLoop.main)
            .sink { [weak self] id in self?.observeRestaurant(id) }
            .store(in: &cancellables)
    }

    deinit { restaurantListener?.remove() }

    private func observeRestaurant(_ id: String) {
        restaurantListener?.remove()
        guard !id.isEmpty else { restaurant = nil; return }
        restaurantListener = restaurantRepo.getRestaurantById(id) { [weak self] res in
            if case let .success(r) = res {
                self?.restaurant = r
                self?.recompute(items: self?.items ?? [])
            }
        }
    }

    private func recompute(items: [CartItem]) {
        self.items = items
        self.itemCount = items.reduce(0) { $0 + $1.quantity }
        let sub = cart.getSubtotal()
        let promo = cart.appliedPromo
        let disc = calculateDiscount(subtotal: sub, promo: promo)
        let fee = restaurant?.deliveryFee ?? 2.5
        let service = sub * 0.02   // 2% service fee
        subtotal = sub
        discount = disc
        deliveryFee = fee
        serviceFee = service
        total = max(0, sub + fee + service - disc)
    }

    @discardableResult
    func addItem(_ item: CartItem) -> Bool {
        let added = cart.addItem(item)
        if !added {
            showRestaurantConflictDialog = true
            pendingItem = item
        }
        return added
    }

    func confirmRestaurantSwitch() {
        guard let item = pendingItem else { return }
        cart.clearAndAdd(item)
        showRestaurantConflictDialog = false
        pendingItem = nil
    }

    func dismissConflictDialog() {
        showRestaurantConflictDialog = false
        pendingItem = nil
    }

    func removeItem(_ itemId: String) { cart.removeItem(itemId) }
    func updateQuantity(_ itemId: String, _ quantity: Int) { cart.updateQuantity(itemId, quantity) }
    func clearCart() { cart.clearCart() }
    func applyPromo(_ promo: Promotion) { cart.applyPromo(promo) }
    func removePromo() { cart.removePromo() }

    /// Valide un code promo auprès du restaurant et l'applique si valide.
    func validateAndApplyPromo(_ code: String, onResult: @escaping (Bool, String) -> Void) {
        guard !code.trimmingCharacters(in: .whitespaces).isEmpty else { onResult(false, "Entrez un code"); return }
        guard let restaurantId = restaurant?.id, !restaurantId.isEmpty else { onResult(false, "Panier vide"); return }
        Task {
            switch await restaurantRepo.validatePromoCode(code, restaurantId) {
            case .success(let promo):
                cart.applyPromo(promo)
                onResult(true, "Code \(promo.code) appliqué !")
            case .failure(let m): onResult(false, m)
            case .loading: break
            }
        }
    }

    private func calculateDiscount(subtotal: Double, promo: Promotion?) -> Double {
        guard let promo, subtotal >= promo.minimumOrder else { return 0 }
        switch promo.type {
        case .PERCENTAGE:    return subtotal * (promo.value / 100)
        case .FIXED_AMOUNT:  return min(promo.value, subtotal)
        case .FREE_DELIVERY: return restaurant?.deliveryFee ?? 0
        case .BUY_ONE_GET_ONE: return subtotal / 2
        }
    }
}
