import Foundation
import FirebaseFirestore

// Port de OrderRepository.kt — commandes (client / restaurant / livreur).
final class OrderRepository {
    static let shared = OrderRepository()
    private let db = Firestore.firestore()

    // ── Place Order ───────────────────────────────────────────────────────────────

    func createOrder(_ order: Order) async -> Resource<String> {
        do {
            var newOrder = order
            newOrder.orderNumber = Self.generateOrderNumber()
            let ref = try db.collection("orders").addDocument(from: newOrder)
            return .success(ref.documentID)
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Client Orders ─────────────────────────────────────────────────────────────

    func getClientOrders(_ clientId: String, callback: @escaping ([Order]) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .whereField("clientId", isEqualTo: clientId)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) } ?? [])
            }
    }

    func getActiveClientOrder(_ clientId: String, callback: @escaping (Order?) -> Void) -> ListenerRegistration {
        let active = [OrderStatus.PENDING, .CONFIRMED, .PREPARING, .READY, .PICKED_UP, .IN_DELIVERY].map(\.rawValue)
        return db.collection("orders")
            .whereField("clientId", isEqualTo: clientId)
            .whereField("status", in: active)
            .limit(to: 1)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) }.first)
            }
    }

    func getOrderById(_ orderId: String, callback: @escaping (Order?) -> Void) -> ListenerRegistration {
        db.collection("orders").document(orderId)
            .addSnapshotListener { snap, _ in
                callback(try? snap?.data(as: Order.self))
            }
    }

    // ── Restaurant Orders ───────────────────────────────────────────────────────

    func getRestaurantOrders(_ restaurantId: String, callback: @escaping ([Order]) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .whereField("restaurantId", isEqualTo: restaurantId)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) } ?? [])
            }
    }

    func getRestaurantActiveOrders(_ restaurantId: String, callback: @escaping ([Order]) -> Void) -> ListenerRegistration {
        let active = [OrderStatus.PENDING, .CONFIRMED, .PREPARING].map(\.rawValue)
        return db.collection("orders")
            .whereField("restaurantId", isEqualTo: restaurantId)
            .whereField("status", in: active)
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) } ?? [])
            }
    }

    // ── Delivery Orders ───────────────────────────────────────────────────────────

    func getAvailableDeliveries(callback: @escaping ([Order]) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .whereField("status", isEqualTo: OrderStatus.READY.rawValue)
            .whereField("deliveryDriverId", isEqualTo: "")
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) } ?? [])
            }
    }

    func getDriverActiveDelivery(_ driverId: String, callback: @escaping (Order?) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .whereField("deliveryDriverId", isEqualTo: driverId)
            .whereField("status", isEqualTo: OrderStatus.IN_DELIVERY.rawValue)
            .limit(to: 1)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) }.first)
            }
    }

    func getDriverOrders(_ driverId: String, callback: @escaping ([Order]) -> Void) -> ListenerRegistration {
        db.collection("orders")
            .whereField("deliveryDriverId", isEqualTo: driverId)
            .order(by: "createdAt", descending: true)
            .limit(to: 100)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Order.self) } ?? [])
            }
    }

    // ── Update Order ──────────────────────────────────────────────────────────────

    func updateOrderStatus(_ orderId: String, _ status: OrderStatus, _ message: String = "") async -> Resource<Void> {
        do {
            let timeline = OrderTimeline(status: status, timestamp: Date(), message: message)
            let timelineData = try Firestore.Encoder().encode(timeline)
            try await db.collection("orders").document(orderId).updateData([
                "status": status.rawValue,
                "timeline": FieldValue.arrayUnion([timelineData]),
                "updatedAt": FieldValue.serverTimestamp()
            ])
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func assignDriverToOrder(_ orderId: String, _ driver: DeliveryDriver) async -> Resource<Void> {
        do {
            try await db.collection("orders").document(orderId).updateData([
                "deliveryDriverId": driver.id ?? "",
                "deliveryDriverName": "\(driver.firstName) \(driver.lastName)",
                "deliveryDriverPhone": driver.phone,
                "status": OrderStatus.PICKED_UP.rawValue
            ])
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func updateDriverLocation(_ orderId: String, _ lat: Double, _ lng: Double) async -> Resource<Void> {
        do {
            try await db.collection("orders").document(orderId).updateData([
                "driverLatitude": lat, "driverLongitude": lng
            ])
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func cancelOrder(_ orderId: String, _ reason: String) async -> Resource<Void> {
        await updateOrderStatus(orderId, .CANCELLED, reason)
    }

    // ── Utility ─────────────────────────────────────────────────────────────────

    private static func generateOrderNumber() -> String {
        let chars = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        return "KM-" + String((0..<8).map { _ in chars.randomElement()! })
    }
}
