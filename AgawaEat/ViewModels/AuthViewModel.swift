import Foundation
import FirebaseFirestore

// Port de AuthViewModel.kt
@MainActor
final class AuthViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var user: User?
    @Published var error: String?
    @Published var isLoggedIn = false

    private let repo = AuthRepository.shared
    private var listener: ListenerRegistration?

    var currentUserUid: String? { repo.currentUser?.uid }
    var loggedIn: Bool { repo.isLoggedIn }

    init() { observeCurrentUser() }

    deinit { listener?.remove() }

    private func observeCurrentUser() {
        listener?.remove()
        listener = repo.observeCurrentUser { [weak self] user in
            guard let self else { return }
            self.user = user
            self.isLoggedIn = user != nil
            if user != nil { Task { await self.repo.updateFcmToken() } }
        }
    }

    func signIn(email: String, password: String) {
        Task {
            isLoading = true; error = nil
            switch await repo.signInWithEmail(email, password) {
            case .success(let u): user = u; isLoggedIn = true; observeCurrentUser()
            case .failure(let m): error = m
            case .loading: break
            }
            isLoading = false
        }
    }

    func register(email: String, password: String, firstName: String,
                  lastName: String, phone: String, userType: UserType) {
        Task {
            isLoading = true; error = nil
            switch await repo.registerWithEmail(
                email: email, password: password, firstName: firstName,
                lastName: lastName, phone: phone, userType: userType
            ) {
            case .success(let u): user = u; isLoggedIn = true; observeCurrentUser()
            case .failure(let m): error = m
            case .loading: break
            }
            isLoading = false
        }
    }

    func sendPasswordReset(email: String, onSuccess: @escaping () -> Void) {
        Task {
            isLoading = true
            switch await repo.sendPasswordReset(email) {
            case .success: isLoading = false; onSuccess()
            case .failure(let m): isLoading = false; error = m
            case .loading: break
            }
        }
    }

    func signOut() {
        repo.signOut()
        listener?.remove(); listener = nil
        user = nil; isLoggedIn = false; error = nil
    }

    func clearError() { error = nil }
}
