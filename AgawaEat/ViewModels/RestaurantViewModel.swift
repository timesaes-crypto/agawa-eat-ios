import Foundation
import FirebaseFirestore

// Port de RestaurantViewModel.kt
@MainActor
final class RestaurantViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var restaurant: Restaurant?
    @Published var menuCategories: [MenuCategory] = []
    @Published var menuItems: [MenuItem] = []
    @Published var selectedCategory: String?
    @Published var reviews: [Review] = []
    @Published var activeOrders: [Order] = []
    @Published var allOrders: [Order] = []
    @Published var todayRevenue: Double = 0
    @Published var totalOrders: Int = 0
    @Published var promotions: [Promotion] = []
    @Published var error: String?
    @Published var successMessage: String?

    private let repo = RestaurantRepository.shared
    private let orderRepo = OrderRepository.shared
    private var listeners: [ListenerRegistration] = []

    deinit { listeners.forEach { $0.remove() } }

    // ── Inscription : création du restaurant ─────────────────────────────────────
    func createOwnerRestaurant(_ restaurant: Restaurant, onResult: @escaping (Bool) -> Void) {
        Task {
            isLoading = true; error = nil
            switch await repo.createRestaurant(restaurant) {
            case .success:
                isLoading = false
                successMessage = "Restaurant créé ! Vérification sous 24-48h."
                onResult(true)
            case .failure(let m):
                isLoading = false; error = m; onResult(false)
            case .loading: break
            }
        }
    }

    // ── Owner Dashboard ───────────────────────────────────────────────────────────
    func loadOwnerRestaurant(_ ownerId: String) {
        isLoading = true
        listeners.append(repo.getOwnerRestaurant(ownerId) { [weak self] restaurant in
            guard let self else { return }
            self.restaurant = restaurant
            self.isLoading = false
            if let id = restaurant?.id {
                self.loadMenuData(id)
                self.loadOrders(id)
                self.loadReviews(id)
                self.loadPromotions(id)
            }
        })
    }

    // ── Client View ───────────────────────────────────────────────────────────────
    func loadRestaurantForClient(_ restaurantId: String) {
        listeners.append(repo.getRestaurantById(restaurantId) { [weak self] res in
            guard let self else { return }
            switch res {
            case .success(let r):
                self.restaurant = r
                self.loadMenuData(restaurantId)
                self.loadReviews(restaurantId)
            case .failure(let m): self.error = m
            case .loading: break
            }
        })
    }

    private func loadMenuData(_ restaurantId: String) {
        listeners.append(repo.getMenuCategories(restaurantId) { [weak self] in self?.menuCategories = $0 })
        listeners.append(repo.getMenuItems(restaurantId) { [weak self] in self?.menuItems = $0 })
    }

    private func loadOrders(_ restaurantId: String) {
        listeners.append(orderRepo.getRestaurantActiveOrders(restaurantId) { [weak self] in self?.activeOrders = $0 })
        listeners.append(orderRepo.getRestaurantOrders(restaurantId) { [weak self] orders in
            self?.allOrders = orders
            self?.totalOrders = orders.count
        })
    }

    private func loadReviews(_ restaurantId: String) {
        listeners.append(repo.getRestaurantReviews(restaurantId) { [weak self] in self?.reviews = $0 })
    }

    private func loadPromotions(_ restaurantId: String) {
        listeners.append(repo.getRestaurantPromotions(restaurantId) { [weak self] in self?.promotions = $0 })
    }

    // ── Menu Management ───────────────────────────────────────────────────────────
    func addMenuItem(_ item: MenuItem) {
        guard let restaurantId = restaurant?.id else { return }
        Task {
            switch await repo.addMenuItem(restaurantId, item) {
            case .success: successMessage = "Plat ajouté avec succès"
            case .failure(let m): error = m
            case .loading: break
            }
        }
    }

    func updateMenuItem(_ itemId: String, _ updates: [String: Any]) {
        guard let restaurantId = restaurant?.id else { return }
        Task { _ = await repo.updateMenuItem(restaurantId, itemId, updates) }
    }

    func toggleMenuItemAvailability(_ item: MenuItem) {
        guard let id = item.id else { return }
        updateMenuItem(id, ["isAvailable": !item.isAvailable])
    }

    func deleteMenuItem(_ itemId: String) {
        guard let restaurantId = restaurant?.id else { return }
        Task { _ = await repo.deleteMenuItem(restaurantId, itemId) }
    }

    // ── Order Management ──────────────────────────────────────────────────────────
    func confirmOrder(_ orderId: String) {
        Task { _ = await orderRepo.updateOrderStatus(orderId, .CONFIRMED, "Commande confirmée") }
    }
    func markPreparing(_ orderId: String) {
        Task { _ = await orderRepo.updateOrderStatus(orderId, .PREPARING, "En cours de préparation") }
    }
    func markReady(_ orderId: String) {
        Task { _ = await orderRepo.updateOrderStatus(orderId, .READY, "Prêt pour la livraison") }
    }
    func rejectOrder(_ orderId: String) {
        Task { _ = await orderRepo.cancelOrder(orderId, "Refusée par le restaurant") }
    }

    func setSelectedCategory(_ categoryId: String?) { selectedCategory = categoryId }

    var filteredMenuItems: [MenuItem] {
        if let cat = selectedCategory { return menuItems.filter { $0.categoryId == cat } }
        return menuItems
    }

    // ── Restaurant Profile ────────────────────────────────────────────────────────
    func updateRestaurantProfile(_ updates: [String: Any]) {
        guard let id = restaurant?.id else { return }
        Task { _ = await repo.updateRestaurant(id, updates) }
    }

    func toggleLiveStatus() {
        guard let restaurant else { return }
        updateRestaurantProfile(["isLiveNow": !restaurant.isLiveNow])
    }

    func clearMessages() { error = nil; successMessage = nil }
}
