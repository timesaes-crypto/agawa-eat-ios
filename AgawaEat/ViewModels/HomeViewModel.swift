import Foundation
import FirebaseFirestore

// Port de HomeViewModel.kt
@MainActor
final class HomeViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var nearbyRestaurants: [Restaurant] = []
    @Published var featuredRestaurants: [Restaurant] = []
    @Published var liveRestaurants: [Restaurant] = []
    @Published var searchResults: [Restaurant] = []
    @Published var searchQuery = ""
    @Published var selectedCuisine: CuisineType?
    @Published var userLatitude = Constants.defaultLatitude
    @Published var userLongitude = Constants.defaultLongitude
    @Published var userCity = Constants.defaultCity
    @Published var isSearching = false

    private let repo = RestaurantRepository.shared
    private var listeners: [ListenerRegistration] = []

    init() { loadRestaurants() }

    deinit { listeners.forEach { $0.remove() } }

    private func loadRestaurants() {
        listeners.forEach { $0.remove() }
        listeners.removeAll()
        isLoading = true

        listeners.append(repo.getNearbyRestaurants(userLat: userLatitude, userLng: userLongitude) { [weak self] r in
            self?.nearbyRestaurants = r
            self?.isLoading = false
        })
        listeners.append(repo.getFeaturedRestaurants { [weak self] r in
            self?.featuredRestaurants = r
        })
        listeners.append(repo.getLiveRestaurants { [weak self] r in
            self?.liveRestaurants = r
        })
    }

    func updateLocation(lat: Double, lng: Double, city: String) {
        userLatitude = lat; userLongitude = lng; userCity = city
        loadRestaurants()
    }

    func search(_ query: String) {
        searchQuery = query
        isSearching = !query.isEmpty
        if query.count >= 2 {
            Task { searchResults = await repo.searchRestaurants(query) }
        }
    }

    func filterByCuisine(_ cuisine: CuisineType?) {
        // Toggle : re-tap = désélection (équivaut à "Tout").
        selectedCuisine = (selectedCuisine == cuisine) ? nil : cuisine
    }

    var filteredRestaurants: [Restaurant] {
        let base = isSearching ? searchResults : nearbyRestaurants
        if let cuisine = selectedCuisine {
            return base.filter { $0.cuisineTypes.contains(cuisine) }
        }
        return base
    }
}
