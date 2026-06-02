import Foundation
import UIKit
import StripePaymentSheet

// Présente le PaymentSheet Stripe (carte / Apple Pay / Google Pay équivalent).
// Équivalent de rememberPaymentSheet { … } côté Compose.
@MainActor
enum StripeCheckout {
    // Conserve la référence le temps de la présentation.
    private static var current: PaymentSheet?

    static func present(clientSecret: String, completion: @escaping (Bool) -> Void) {
        var config = PaymentSheet.Configuration()
        config.merchantDisplayName = "AGAWA EAT"
        config.applePay = .init(merchantId: "merchant.com.kameatfood.app", merchantCountryCode: "FR")

        let sheet = PaymentSheet(paymentIntentClientSecret: clientSecret, configuration: config)
        current = sheet

        guard let vc = UIApplication.shared.topViewController else { completion(false); return }
        sheet.present(from: vc) { result in
            current = nil
            switch result {
            case .completed: completion(true)
            case .canceled, .failed: completion(false)
            }
        }
    }
}
