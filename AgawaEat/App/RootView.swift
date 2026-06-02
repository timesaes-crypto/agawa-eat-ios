import SwiftUI

// ── Conteneur de navigation (équivalent KameatNavGraph) ─────────────────────────
struct RootView: View {
    @EnvironmentObject var router: AppRouter

    var body: some View {
        NavigationStack(path: $router.path) {
            rootContent
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Route.self) { route in
                    destination(for: route)
                        .navigationBarBackButtonHidden(true)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .toolbar(.hidden, for: .navigationBar)
        .background(KameatColors.background.ignoresSafeArea())
    }

    @ViewBuilder
    private var rootContent: some View {
        switch router.root {
        case .splash:              SplashView()
        case .onboarding:          OnboardingView()
        case .profileSelection:    ProfileSelectionView()
        case .clientHome:          ClientHomeView()
        case .restaurantDashboard: RestaurantDashboardView()
        case .deliveryDashboard:   DeliveryDashboardView()
        }
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        // Auth
        case .login(let userType):      LoginView(userType: userType)
        case .register(let userType):   RegisterView(userType: userType)
        case .forgotPassword:           ForgotPasswordView()
        // Client
        case .restaurantDetail(let id): RestaurantDetailView(restaurantId: id)
        case .search:                   SearchView()
        case .cart:                     CartView()
        case .clientOnboarding:         ClientOnboardingView()
        case .checkout:                 CheckoutView()
        case .orderTracking(let id):    OrderTrackingView(orderId: id)
        case .orderHistory:             OrderHistoryView()
        case .orderDetail(let id):      OrderDetailView(orderId: id)
        case .favorites:                FavoritesView()
        case .clientProfile:            ClientProfileView()
        case .loyalty:                  LoyaltyView()
        case .notifications:            NotificationsView()
        case .addresses:                AddressManagementView()
        // Restaurant
        case .restaurantRegistration:   RestaurantRegistrationView()
        case .menuManagement:           MenuManagementView()
        case .addMenuItem(let catId):   AddMenuItemView(categoryId: catId)
        case .editMenuItem(let itemId): EditMenuItemView(itemId: itemId)
        case .orderManagement:          OrderManagementView()
        case .restaurantStatistics:     RestaurantStatisticsView()
        case .liveStream:               LiveStreamView()
        case .restaurantPromotions:     RestaurantPromotionsView()
        case .restaurantProfile:        RestaurantProfileView()
        case .withdrawal(let userType): WithdrawalView(userType: userType)
        // Delivery
        case .deliveryRegistration:     DeliveryRegistrationView()
        case .activeDelivery(let id):   ActiveDeliveryView(orderId: id)
        case .deliveryEarnings:         DeliveryEarningsView()
        case .deliveryProfile:          DeliveryProfileView()
        }
    }
}

// ── En-tête réutilisable (barre custom, on cache la nav bar système) ────────────
struct KameatHeader: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold))
                        .foregroundColor(KameatColors.gold)
                        .frame(width: 40, height: 40)
                }
            }
            Text(title).font(KFont.titleLarge).foregroundColor(KameatColors.textPrimary)
            Spacer()
            trailing
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(KameatColors.background)
    }
}
