import Foundation
import FirebaseFirestore

// Port de WalletViewModel.kt — solde & retraits (restaurant / livreur).
@MainActor
final class WalletViewModel: ObservableObject {
    @Published var availableBalance: Double = 0
    @Published var isSubmitting = false
    @Published var withdrawalHistory: [WithdrawalRequest] = []
    @Published var successMessage: String?
    @Published var error: String?

    private let paymentRepo = PaymentRepository.shared
    private let restaurantRepo = RestaurantRepository.shared
    private let authRepo = AuthRepository.shared
    private var listener: ListenerRegistration?

    deinit { listener?.remove() }

    func loadBalance(userType: UserType) {
        guard let userId = authRepo.currentUser?.uid else { return }
        Task {
            // Historique des retraits
            if case let .success(history) = await paymentRepo.getWithdrawalHistory(userId) {
                withdrawalHistory = history
            }
        }
        // Solde du restaurant (temps réel)
        if userType == .RESTAURANT {
            listener = restaurantRepo.getOwnerRestaurant(userId) { [weak self] restaurant in
                self?.availableBalance = restaurant?.pendingBalance ?? 0
            }
        }
    }

    func requestWithdrawal(userType: UserType, amount: Double, method: PaymentMethod, destinationDetails: String) {
        guard let userId = authRepo.currentUser?.uid else { error = "Vous devez être connecté"; return }
        guard amount > 0 else { error = "Montant invalide"; return }
        guard amount <= availableBalance else {
            error = "Solde insuffisant (\(availableBalance.asPrice) disponibles)"; return
        }
        guard !destinationDetails.trimmingCharacters(in: .whitespaces).isEmpty else {
            error = "Renseignez vos coordonnées de paiement"; return
        }
        Task {
            isSubmitting = true; error = nil
            var request = WithdrawalRequest()
            request.userId = userId
            request.userType = userType
            request.amount = amount
            request.method = method
            request.destinationDetails = destinationDetails
            request.status = .PENDING
            switch await paymentRepo.createWithdrawalRequest(request) {
            case .success:
                isSubmitting = false
                successMessage = "Demande de retrait de \(amount.asPrice) envoyée ! Traitement sous 24-48h."
            case .failure(let m): isSubmitting = false; error = m
            case .loading: break
            }
        }
    }

    func clearMessages() { successMessage = nil; error = nil }
}
