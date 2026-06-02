import SwiftUI
import FirebaseCore
import FirebaseMessaging
import GoogleSignIn
import UserNotifications
import StripeCore

// ── App entry ───────────────────────────────────────────────────────────────────
@main
struct AgawaEatApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var router = AppRouter()
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var cartViewModel = CartViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(router)
                .environmentObject(authViewModel)
                .environmentObject(cartViewModel)
                .preferredColorScheme(.dark)
                .tint(KameatColors.gold)
                .onOpenURL { url in
                    // Google Sign-In callback
                    GIDSignIn.sharedInstance.handle(url)
                }
        }
    }
}

// ── AppDelegate : Firebase + FCM ─────────────────────────────────────────────────
final class AppDelegate: NSObject, UIApplicationDelegate, MessagingDelegate, UNUserNotificationCenterDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseApp.configure()
        StripeAPI.defaultPublishableKey = AppConfig.stripePublishableKey
        // Google Sign-In : récupère le clientID depuis la config Firebase iOS.
        if let clientID = FirebaseApp.app()?.options.clientID {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }
        Messaging.messaging().delegate = self
        UNUserNotificationCenter.current().delegate = self

        // Demande l'autorisation de notifications (FCM)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
        application.registerForRemoteNotifications()
        return true
    }

    // APNs token → Firebase
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }

    // FCM token rafraîchi
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        // Le token est sauvegardé via AuthRepository.updateFcmToken() après connexion.
    }

    // Notifications au premier plan
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .badge, .sound]
    }
}
