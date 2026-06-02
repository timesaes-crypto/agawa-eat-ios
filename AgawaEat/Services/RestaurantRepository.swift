import Foundation
import FirebaseFirestore

// Port de RestaurantRepository.kt — restaurants, menus, avis, promos.
final class RestaurantRepository {
    static let shared = RestaurantRepository()
    private let db = Firestore.firestore()

    // ── Restaurants ─────────────────────────────────────────────────────────────

    func getNearbyRestaurants(
        userLat: Double, userLng: Double, radiusKm: Double = 10,
        callback: @escaping ([Restaurant]) -> Void
    ) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("isActive", isEqualTo: true)
            .whereField("isVerified", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                let all = snap?.documents.compactMap { try? $0.data(as: Restaurant.self) } ?? []
                let withCoords = all.filter { $0.address.latitude != 0 && $0.address.longitude != 0 }
                let nearby = withCoords
                    .filter { Self.haversine(userLat, userLng, $0.address.latitude, $0.address.longitude) <= radiusKm }
                    .sorted { Self.haversine(userLat, userLng, $0.address.latitude, $0.address.longitude)
                            < Self.haversine(userLat, userLng, $1.address.latitude, $1.address.longitude) }
                // Fallback : si aucun proche, montrer tous les actifs (scroll jamais vide).
                callback(nearby.isEmpty ? all : nearby)
            }
    }

    func getAllActiveRestaurants(callback: @escaping ([Restaurant]) -> Void) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("isActive", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Restaurant.self) } ?? [])
            }
    }

    func getRestaurantsByCity(_ city: String, callback: @escaping ([Restaurant]) -> Void) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("address.city", isEqualTo: city)
            .whereField("isActive", isEqualTo: true)
            .order(by: "isFeatured", descending: true)
            .order(by: "averageRating", descending: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Restaurant.self) } ?? [])
            }
    }

    func getFeaturedRestaurants(callback: @escaping ([Restaurant]) -> Void) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("isFeatured", isEqualTo: true)
            .whereField("isActive", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Restaurant.self) } ?? [])
            }
    }

    func getLiveRestaurants(callback: @escaping ([Restaurant]) -> Void) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("isLiveNow", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Restaurant.self) } ?? [])
            }
    }

    func getRestaurantById(_ id: String, callback: @escaping (Resource<Restaurant>) -> Void) -> ListenerRegistration {
        db.collection("restaurants").document(id)
            .addSnapshotListener { snap, error in
                if let error { callback(.failure(error.localizedDescription)); return }
                if let r = try? snap?.data(as: Restaurant.self) { callback(.success(r)) }
                else { callback(.failure("Restaurant introuvable")) }
            }
    }

    func searchRestaurants(_ query: String) async -> [Restaurant] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        do {
            let snap = try await db.collection("restaurants")
                .whereField("isActive", isEqualTo: true).getDocuments()
            let all = snap.documents.compactMap { try? $0.data(as: Restaurant.self) }
            return all.filter { r in
                r.name.lowercased().contains(q) ||
                r.address.city.lowercased().contains(q) ||
                r.shortDescription.lowercased().contains(q) ||
                r.cuisineTypes.contains { $0.rawValue.lowercased().contains(q) } ||
                r.tags.contains { $0.lowercased().contains(q) } ||
                r.specialties.contains { $0.lowercased().contains(q) }
            }
        } catch { return [] }
    }

    func createRestaurant(_ restaurant: Restaurant) async -> Resource<String> {
        do {
            let ref = try db.collection("restaurants").addDocument(from: restaurant)
            return .success(ref.documentID)
        } catch { return .failure(error.localizedDescription) }
    }

    func updateRestaurant(_ id: String, _ updates: [String: Any]) async -> Resource<Void> {
        do {
            try await db.collection("restaurants").document(id).updateData(updates)
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func getOwnerRestaurant(_ ownerId: String, callback: @escaping (Restaurant?) -> Void) -> ListenerRegistration {
        db.collection("restaurants")
            .whereField("ownerId", isEqualTo: ownerId)
            .limit(to: 1)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Restaurant.self) }.first)
            }
    }

    // ── Menu ────────────────────────────────────────────────────────────────────

    func getMenuCategories(_ restaurantId: String, callback: @escaping ([MenuCategory]) -> Void) -> ListenerRegistration {
        db.collection("restaurants").document(restaurantId).collection("categories")
            .order(by: "sortOrder")
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: MenuCategory.self) } ?? [])
            }
    }

    func getMenuItems(_ restaurantId: String, callback: @escaping ([MenuItem]) -> Void) -> ListenerRegistration {
        db.collection("restaurants").document(restaurantId).collection("menu")
            .whereField("isAvailable", isEqualTo: true)
            .order(by: "sortOrder")
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: MenuItem.self) } ?? [])
            }
    }

    func getMenuItemsByCategory(_ restaurantId: String, _ categoryId: String, callback: @escaping ([MenuItem]) -> Void) -> ListenerRegistration {
        db.collection("restaurants").document(restaurantId).collection("menu")
            .whereField("categoryId", isEqualTo: categoryId)
            .whereField("isAvailable", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: MenuItem.self) } ?? [])
            }
    }

    func addMenuItem(_ restaurantId: String, _ item: MenuItem) async -> Resource<String> {
        do {
            let ref = try db.collection("restaurants").document(restaurantId)
                .collection("menu").addDocument(from: item)
            return .success(ref.documentID)
        } catch { return .failure(error.localizedDescription) }
    }

    func updateMenuItem(_ restaurantId: String, _ itemId: String, _ updates: [String: Any]) async -> Resource<Void> {
        do {
            try await db.collection("restaurants").document(restaurantId)
                .collection("menu").document(itemId).updateData(updates)
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func deleteMenuItem(_ restaurantId: String, _ itemId: String) async -> Resource<Void> {
        do {
            try await db.collection("restaurants").document(restaurantId)
                .collection("menu").document(itemId).delete()
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Reviews ─────────────────────────────────────────────────────────────────

    func getRestaurantReviews(_ restaurantId: String, callback: @escaping ([Review]) -> Void) -> ListenerRegistration {
        db.collection("reviews")
            .whereField("restaurantId", isEqualTo: restaurantId)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Review.self) } ?? [])
            }
    }

    func submitReview(_ review: Review) async -> Resource<Void> {
        do {
            _ = try db.collection("reviews").addDocument(from: review)
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Promotions ──────────────────────────────────────────────────────────────

    func getRestaurantPromotions(_ restaurantId: String, callback: @escaping ([Promotion]) -> Void) -> ListenerRegistration {
        db.collection("promotions")
            .whereField("restaurantId", isEqualTo: restaurantId)
            .whereField("isActive", isEqualTo: true)
            .addSnapshotListener { snap, _ in
                callback(snap?.documents.compactMap { try? $0.data(as: Promotion.self) } ?? [])
            }
    }

    func validatePromoCode(_ code: String, _ restaurantId: String) async -> Resource<Promotion> {
        do {
            let snap = try await db.collection("promotions")
                .whereField("code", isEqualTo: code.uppercased())
                .whereField("isActive", isEqualTo: true)
                .getDocuments()
            if let promo = snap.documents.compactMap({ try? $0.data(as: Promotion.self) }).first {
                return .success(promo)
            }
            return .failure("Code invalide ou expiré")
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Utility ─────────────────────────────────────────────────────────────────

    static func haversine(_ lat1: Double, _ lng1: Double, _ lat2: Double, _ lng2: Double) -> Double {
        let r = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLng = (lng2 - lng1) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180) * sin(dLng / 2) * sin(dLng / 2)
        return r * 2 * atan2(sqrt(a), sqrt(1 - a))
    }
}
