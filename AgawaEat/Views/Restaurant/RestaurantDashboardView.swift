import SwiftUI

// Port de RestaurantDashboardScreen.kt
struct RestaurantDashboardView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = RestaurantViewModel()

    private let actions: [(String, String, Route)] = [
        ("menucard.fill", "Menu", .menuManagement),
        ("bag.fill", "Commandes", .orderManagement),
        ("chart.bar.fill", "Statistiques", .restaurantStatistics),
        ("tv.fill", "Live", .liveStream),
        ("tag.fill", "Promos", .restaurantPromotions),
        ("storefront.fill", "Mon profil", .restaurantProfile)
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    VStack(spacing: 16) {
                        statsGrid
                        if !vm.activeOrders.isEmpty { activeOrdersAlert }
                        if (vm.restaurant?.pendingBalance ?? 0) > 0 { withdrawBanner }
                        Text("Actions rapides").font(KFont.titleMedium.weight(.bold))
                            .foregroundColor(KameatColors.textPrimary).frame(maxWidth: .infinity, alignment: .leading)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(actions.enumerated()), id: \.offset) { _, a in
                                    Button { router.push(a.2) } label: {
                                        VStack(spacing: 6) {
                                            Image(systemName: a.0).font(.system(size: 26)).foregroundColor(KameatColors.gold)
                                            Text(a.1).font(KFont.labelSmall).foregroundColor(KameatColors.textSecondary)
                                        }
                                        .frame(width: 90, height: 90)
                                        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        if !vm.allOrders.isEmpty {
                            SectionHeader(title: "Commandes récentes", actionText: "Voir tout") { router.push(.orderManagement) }
                            ForEach(vm.allOrders.prefix(5).map { $0 }) { order in recentOrderCard(order) }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .task {
            if let id = auth.user?.id { vm.loadOwnerRestaurant(id) }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Tableau de bord").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                Text(vm.restaurant?.name ?? "Mon Restaurant").font(KFont.titleLarge.weight(.black)).foregroundColor(KameatColors.textPrimary)
            }
            Spacer()
            Button {
                vm.updateRestaurantProfile(["isOpen": !(vm.restaurant?.isOpen ?? false)])
            } label: {
                HStack(spacing: 8) {
                    Circle().fill(vm.restaurant?.isOpen == true ? KameatColors.success : KameatColors.error).frame(width: 8, height: 8)
                    Text(vm.restaurant?.isOpen == true ? "Ouvert" : "Fermé")
                        .font(KFont.labelSmall.weight(.bold))
                        .foregroundColor(vm.restaurant?.isOpen == true ? KameatColors.success : KameatColors.error)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(vm.restaurant?.isOpen == true ? KameatColors.successSubtle : KameatColors.errorSubtle)
                .clipShape(Capsule())
            }
            Button { auth.signOut(); router.setRoot(.profileSelection) } label: {
                Image(systemName: "rectangle.portrait.and.arrow.right").foregroundColor(KameatColors.textTertiary)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    private var statsGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                statCard("📦", "\(vm.activeOrders.count)", "Commandes actives", KameatColors.warning)
                statCard("💰", String(format: "%.0f€", vm.restaurant?.pendingBalance ?? 0), "Solde disponible", KameatColors.success)
            }
            HStack(spacing: 12) {
                statCard("⭐", (vm.restaurant?.averageRating ?? 0).asRating, "Note moyenne", KameatColors.gold)
                statCard("📝", "\(vm.totalOrders)", "Total commandes", KameatColors.info)
            }
        }
    }

    private func statCard(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(icon).font(.system(size: 24))
            Text(value).font(KFont.headlineSmall.weight(.black)).foregroundColor(color)
            Text(label).font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var activeOrdersAlert: some View {
        Button { router.push(.orderManagement) } label: {
            HStack(spacing: 12) {
                Text("🔔").font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(vm.activeOrders.count) commande(s) en attente").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.warning)
                    Text("Cliquez pour gérer vos commandes").font(KFont.bodySmall).foregroundColor(KameatColors.warning.opacity(0.8))
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(KameatColors.warning)
            }
            .padding(16).background(KameatColors.warningSubtle).clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var withdrawBanner: some View {
        Button { router.push(.withdrawal(userType: "RESTAURANT")) } label: {
            HStack(spacing: 12) {
                Text("💳").font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Retirer vos gains").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textOnGold)
                    Text("\((vm.restaurant?.pendingBalance ?? 0).asPrice) disponibles").font(KFont.bodyMedium).foregroundColor(KameatColors.textOnGold)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(KameatColors.textOnGold)
            }
            .padding(16).background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private func recentOrderCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("#\(order.orderNumber)").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                OrderStatusBadge(status: order.status)
            }
            Text(order.items.map { "\($0.quantity)× \($0.name)" }.joined(separator: ", "))
                .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary).lineLimit(2)
            Text(order.total.asPrice).font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            HStack(spacing: 8) {
                switch order.status {
                case .PENDING:
                    smallButton("Confirmer", KameatColors.success) { vm.confirmOrder(order.id ?? "") }
                case .CONFIRMED:
                    smallButton("Préparer", KameatColors.warning) { vm.markPreparing(order.id ?? "") }
                case .PREPARING:
                    smallButton("Prêt !", KameatColors.info) { vm.markReady(order.id ?? "") }
                default: EmptyView()
                }
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func smallButton(_ title: String, _ color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(KFont.labelMedium).foregroundColor(.white)
                .padding(.horizontal, 14).frame(height: 36)
                .background(color).clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }
}
