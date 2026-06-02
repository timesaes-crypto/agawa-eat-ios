import Foundation
import FirebaseFirestore
import FirebaseFunctions

/// Résultat d'un PaymentIntent Stripe.
struct StripeIntent { let clientSecret: String; let paymentIntentId: String }
/// Résultat d'un paiement Mobile Money (URL de redirection ou référence).
struct MobileMoneyInit { let paymentUrl: String?; let reference: String? }

// Port de PaymentRepository.kt — retraits + Cloud Functions paiement.
final class PaymentRepository {
    static let shared = PaymentRepository()
    private let db = Firestore.firestore()
    // Backend déployé en europe-west1 (projet kameat-food).
    private let functions = Functions.functions(region: "europe-west1")

    // Méthodes de paiement par région
    let francePaymentMethods: [PaymentMethod] = [.CARD, .PAYPAL, .APPLE_PAY, .GOOGLE_PAY]
    let africaPaymentMethods: [PaymentMethod] = [
        .ORANGE_MONEY, .MTN_MONEY, .WAVE, .MOOV_MONEY, .FREE_MONEY, .AIRTEL_MONEY, .MPESA, .CARD
    ]

    // ── Withdrawal Requests ───────────────────────────────────────────────────────

    func createWithdrawalRequest(_ request: WithdrawalRequest) async -> Resource<String> {
        do {
            let ref = try db.collection("withdrawals").addDocument(from: request)
            return .success(ref.documentID)
        } catch { return .failure(error.localizedDescription) }
    }

    func getWithdrawalHistory(_ userId: String) async -> Resource<[WithdrawalRequest]> {
        do {
            let snap = try await db.collection("withdrawals")
                .whereField("userId", isEqualTo: userId)
                .order(by: "createdAt", descending: true)
                .getDocuments()
            return .success(snap.documents.compactMap { try? $0.data(as: WithdrawalRequest.self) })
        } catch { return .failure(error.localizedDescription) }
    }

    func updateRestaurantBalance(_ restaurantId: String, _ amount: Double) async -> Resource<Void> {
        do {
            try await db.collection("restaurants").document(restaurantId)
                .updateData(["pendingBalance": FieldValue.increment(amount)])
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    func updateDriverBalance(_ driverId: String, _ amount: Double) async -> Resource<Void> {
        do {
            try await db.collection("drivers").document(driverId)
                .updateData(["pendingBalance": FieldValue.increment(amount)])
            return .success(())
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Stripe (carte bancaire) ─────────────────────────────────────────────────

    func createStripePaymentIntent(amount: Double, orderId: String) async -> Resource<StripeIntent> {
        do {
            let result = try await functions.httpsCallable("createStripePaymentIntent")
                .call(["amount": amount, "currency": "eur", "orderId": orderId])
            guard let data = result.data as? [String: Any],
                  let secret = data["clientSecret"] as? String else {
                return .failure("clientSecret manquant")
            }
            return .success(StripeIntent(clientSecret: secret, paymentIntentId: data["paymentIntentId"] as? String ?? ""))
        } catch { return .failure(error.localizedDescription) }
    }

    // ── Mobile Money (Cloud Functions opérateur) ────────────────────────────────

    func initiateMobileMoneyPayment(
        method: PaymentMethod, phoneNumber: String, amount: Double, orderId: String
    ) async -> Resource<MobileMoneyInit> {
        let functionName: String
        switch method {
        case .ORANGE_MONEY: functionName = "initOrangeMoneyPayment"
        case .WAVE:         functionName = "initWavePayment"
        case .MTN_MONEY:    functionName = "initMtnMoneyPayment"
        case .MOOV_MONEY:   functionName = "initMoovMoneyPayment"
        default: return .failure("Opérateur non supporté")
        }
        do {
            let result = try await functions.httpsCallable(functionName)
                .call(["amount": amount, "phoneNumber": phoneNumber, "orderId": orderId])
            let data = result.data as? [String: Any] ?? [:]
            let reference = (data["referenceId"] ?? data["transactionId"] ?? data["payToken"]) as? String
            return .success(MobileMoneyInit(paymentUrl: data["paymentUrl"] as? String, reference: reference))
        } catch { return .failure(error.localizedDescription) }
    }
}
