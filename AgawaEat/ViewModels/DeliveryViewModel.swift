import Foundation
import FirebaseFirestore

// Port de DeliveryViewModel.kt
@MainActor
final class DeliveryViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var driver: DeliveryDriver?
    @Published var availableOrders: [Order] = []
    @Published var activeDelivery: Order?
    @Published var completedDeliveries: [Order] = []
    @Published var todayEarnings: Double = 0
    @Published var totalEarnings: Double = 0
    @Published var isOnline = false
    @Published var currentLat: Double = 0
    @Published var currentLng: Double = 0
    @Published var registrationDone = false
    @Published var error: String?

    private let orderRepo = OrderRepository.shared
    private let authRepo = AuthRepository.shared
    private let db = Firestore.firestore()
    private var listeners: [ListenerRegistration] = []

    deinit { listeners.forEach { $0.remove() } }

    /// Charge le document driver (drivers/{uid}) pour pouvoir accepter des courses.
    func loadDriverProfile(_ uid: String) {
        listeners.append(db.collection("drivers").document(uid)
            .addSnapshotListener { [weak self] snap, _ in
                self?.driver = try? snap?.data(as: DeliveryDriver.self)
            })
    }

    /// Inscription livreur : crée le document driver (statut PENDING).
    func registerDriver(_ driver: DeliveryDriver, onResult: @escaping (Bool) -> Void) {
        Task {
            isLoading = true; error = nil
            switch await authRepo.createDriverProfile(driver) {
            case .success: isLoading = false; registrationDone = true; onResult(true)
            case .failure(let m): isLoading = false; error = m; onResult(false)
            case .loading: break
            }
        }
    }

    func loadDriverData(_ driverId: String) {
        listeners.append(orderRepo.getAvailableDeliveries { [weak self] in self?.availableOrders = $0 })
        listeners.append(orderRepo.getDriverActiveDelivery(driverId) { [weak self] in self?.activeDelivery = $0 })
        listeners.append(orderRepo.getDriverOrders(driverId) { [weak self] orders in
            let completed = orders.filter { $0.status == .DELIVERED }
            self?.completedDeliveries = completed
            self?.totalEarnings = completed.reduce(0) { $0 + $1.deliveryFee }
        })
    }

    func acceptDelivery(_ order: Order, driver: DeliveryDriver) {
        Task {
            if case .success = await orderRepo.assignDriverToOrder(order.id ?? "", driver) {
                activeDelivery = order
            }
        }
    }

    func markDelivered(_ orderId: String) {
        Task {
            _ = await orderRepo.updateOrderStatus(orderId, .DELIVERED, "Livraison effectuée")
            activeDelivery = nil
        }
    }

    func updateLocation(lat: Double, lng: Double) {
        currentLat = lat; currentLng = lng
        guard let activeOrderId = activeDelivery?.id else { return }
        Task { _ = await orderRepo.updateDriverLocation(activeOrderId, lat, lng) }
    }

    func toggleOnlineStatus() { isOnline.toggle() }
    func setDriver(_ driver: DeliveryDriver) { self.driver = driver }
    func clearError() { error = nil }
}
