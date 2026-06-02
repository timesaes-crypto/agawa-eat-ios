import Foundation

// Port de Resource.kt — wrapper de résultat (succès / erreur / chargement).
enum Resource<T> {
    case success(T)
    case failure(String)
    case loading

    var value: T? { if case let .success(v) = self { return v } else { return nil } }
    var errorMessage: String? { if case let .failure(m) = self { return m } else { return nil } }
    var isSuccess: Bool { if case .success = self { return true } else { return false } }
    var isError: Bool { if case .failure = self { return true } else { return false } }
    var isLoading: Bool { if case .loading = self { return true } else { return false } }

    @discardableResult
    func onSuccess(_ block: (T) -> Void) -> Resource<T> {
        if case let .success(v) = self { block(v) }
        return self
    }

    @discardableResult
    func onError(_ block: (String) -> Void) -> Resource<T> {
        if case let .failure(m) = self { block(m) }
        return self
    }
}
