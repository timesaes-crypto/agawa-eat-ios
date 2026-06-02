import Foundation
import Combine

// Port de CartRepository.kt — panier en mémoire (singleton observable).
@MainActor
final class CartRepository: ObservableObject {
    static let shared = CartRepository()

    @Published private(set) var cartItems: [CartItem] = []
    @Published private(set) var activeRestaurantId: String = ""
    @Published private(set) var appliedPromo: Promotion? = nil

    /// Ajoute un article. Renvoie false si le panier appartient à un autre restaurant.
    @discardableResult
    func addItem(_ item: CartItem) -> Bool {
        if let first = cartItems.first, first.restaurantId != item.restaurantId {
            return false  // signal : restaurant différent
        }
        activeRestaurantId = item.restaurantId
        if let existing = cartItems.firstIndex(where: {
            $0.menuItemId == item.menuItemId && $0.selectedOptions == item.selectedOptions
        }) {
            cartItems[existing].quantity += item.quantity
        } else {
            var copy = item
            copy.id = UUID().uuidString
            cartItems.append(copy)
        }
        return true
    }

    func removeItem(_ itemId: String) {
        cartItems.removeAll { $0.id == itemId }
        if cartItems.isEmpty { clearCart() }
    }

    func updateQuantity(_ itemId: String, _ quantity: Int) {
        if quantity <= 0 { removeItem(itemId); return }
        if let idx = cartItems.firstIndex(where: { $0.id == itemId }) {
            cartItems[idx].quantity = quantity
        }
    }

    func clearCart() {
        cartItems = []
        activeRestaurantId = ""
        appliedPromo = nil
    }

    func clearAndAdd(_ item: CartItem) {
        clearCart()
        addItem(item)
    }

    func applyPromo(_ promo: Promotion) { appliedPromo = promo }
    func removePromo() { appliedPromo = nil }

    func getSubtotal() -> Double {
        cartItems.reduce(0) { acc, item in
            acc + (item.unitPrice + item.selectedOptions.reduce(0) { $0 + $1.extraPrice }) * Double(item.quantity)
        }
    }

    func getItemCount() -> Int { cartItems.reduce(0) { $0 + $1.quantity } }
}
