import SwiftUI

// ════════════════════════════════════════════════════════════════════════════
//  Port de OrderScreens.kt — Suivi / Historique / Détail
// ════════════════════════════════════════════════════════════════════════════

struct OrderTrackingView: View {
    let orderId: String
    @EnvironmentObject var router: AppRouter
    @StateObject private var vm = OrderViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Suivi de commande", onBack: { router.popToRoot() })
                if let order = vm.currentOrder {
                    ScrollView {
                        VStack(spacing: 16) {
                            statusCard(order)
                            if !order.deliveryDriverId.isEmpty { driverCard(order) }
                            itemsCard(order)
                            Spacer().frame(height: 24)
                        }
                        .padding(16)
                    }
                } else {
                    ProgressView().tint(KameatColors.gold).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .task { vm.observeOrder(orderId) }
    }

    private func statusCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Commande #\(order.orderNumber)").font(KFont.titleMedium.weight(.bold))
                    .foregroundColor(KameatColors.textPrimary)
                Spacer()
                OrderStatusBadge(status: order.status)
            }
            if ![.DELIVERED, .CANCELLED].contains(order.status) {
                HStack(spacing: 8) {
                    Image(systemName: "clock").foregroundColor(KameatColors.gold)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Temps estimé").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                        Text("~\(order.estimatedDeliveryTime) minutes").font(KFont.titleMedium.weight(.bold))
                            .foregroundColor(KameatColors.gold)
                    }
                    Spacer()
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                .background(KameatColors.goldSubtle).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            OrderTimelineView(currentStatus: order.status)
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func driverCard(_ order: Order) -> some View {
        HStack(spacing: 12) {
            ZStack { Circle().fill(KameatColors.goldSubtle).frame(width: 48, height: 48); Text("🛵").font(.system(size: 24)) }
            VStack(alignment: .leading, spacing: 2) {
                Text("Votre livreur").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                Text(order.deliveryDriverName).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
            }
            Spacer()
            Button { dial(order.deliveryDriverPhone) } label: {
                Image(systemName: "phone.fill").foregroundColor(KameatColors.success)
                    .frame(width: 44, height: 44).background(KameatColors.success.opacity(0.15)).clipShape(Circle())
            }
        }
        .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func itemsCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(order.restaurantName).font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            Divider().background(KameatColors.divider)
            ForEach(order.items) { item in
                HStack {
                    Text("\(item.quantity)× \(item.name)").font(KFont.bodyMedium).foregroundColor(KameatColors.textPrimary)
                    Spacer()
                    Text((item.unitPrice * Double(item.quantity)).asPrice).font(KFont.bodyMedium).foregroundColor(KameatColors.gold)
                }
            }
            Divider().background(KameatColors.divider)
            HStack {
                Text("Total").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                Text(order.total.asPrice).font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func dial(_ phone: String) {
        if let url = URL(string: "tel://\(phone.filter { $0.isNumber || $0 == "+" })") { UIApplication.shared.open(url) }
    }
}

// ── Timeline ────────────────────────────────────────────────────────────────────
struct OrderTimelineView: View {
    let currentStatus: OrderStatus
    @State private var pulse = false

    private let steps: [(OrderStatus, String)] = [
        (.PENDING, "Commande reçue"),
        (.CONFIRMED, "Confirmée par le restaurant"),
        (.PREPARING, "En cours de préparation"),
        (.READY, "Prêt pour la livraison"),
        (.IN_DELIVERY, "En route vers vous"),
        (.DELIVERED, "Livré !")
    ]

    private var currentIndex: Int {
        max(0, steps.firstIndex(where: { $0.0 == currentStatus }) ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                let isCompleted = index <= currentIndex
                let isCurrent = index == currentIndex
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        ZStack {
                            Circle().fill(isCompleted && !isCurrent ? KameatColors.success
                                          : (isCurrent ? KameatColors.gold : KameatColors.surfaceVariant))
                                .frame(width: 24, height: 24)
                            if isCompleted && !isCurrent {
                                Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                            } else if isCurrent {
                                Circle().fill(Color.white.opacity(pulse ? 1 : 0.5)).frame(width: 12, height: 12)
                            }
                        }
                        if index < steps.count - 1 {
                            Rectangle().fill(isCompleted ? KameatColors.success : KameatColors.surfaceVariant)
                                .frame(width: 2, height: 32)
                        }
                    }
                    .frame(width: 32)
                    Text(step.1).font(KFont.bodyMedium.weight(isCurrent ? .bold : .regular))
                        .foregroundColor(isCurrent ? KameatColors.gold : (isCompleted ? KameatColors.textPrimary : KameatColors.textTertiary))
                        .padding(.bottom, 32)
                    Spacer()
                }
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true } }
    }
}

// ════════════════════════════════════════════════════════════════════════════
//  Historique
// ════════════════════════════════════════════════════════════════════════════
struct OrderHistoryView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = OrderViewModel()
    @State private var tab = 0

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mes commandes", onBack: { router.pop() })
                Picker("", selection: $tab) {
                    Text("En cours (\(vm.activeOrders.count))").tag(0)
                    Text("Historique").tag(1)
                }
                .pickerStyle(.segmented).padding(16)

                let orders = tab == 0 ? vm.activeOrders : vm.orderHistory
                if orders.isEmpty {
                    Spacer()
                    EmptyState(systemIcon: "bag", title: tab == 0 ? "Aucune commande en cours" : "Aucun historique",
                               subtitle: "Vos commandes apparaîtront ici")
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(orders) { order in
                                Button { router.push(.orderDetail(orderId: order.id ?? "")) } label: { historyCard(order) }
                                    .buttonStyle(.plain)
                            }
                        }.padding(16)
                    }
                }
            }
        }
        .task {
            if let id = auth.user?.id { vm.loadClientOrders(id) }
        }
    }

    private func historyCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(order.restaurantName).font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                OrderStatusBadge(status: order.status)
            }
            Text(order.items.map { "\($0.quantity)× \($0.name)" }.joined(separator: ", "))
                .font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary).lineLimit(2)
            HStack {
                Text("#\(order.orderNumber)").font(KFont.bodySmall).foregroundColor(KameatColors.textTertiary)
                Spacer()
                Text(order.total.asPrice).font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.gold)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// ════════════════════════════════════════════════════════════════════════════
//  Détail
// ════════════════════════════════════════════════════════════════════════════
struct OrderDetailView: View {
    let orderId: String
    @EnvironmentObject var router: AppRouter
    @StateObject private var vm = OrderViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Détail de la commande", onBack: { router.pop() })
                if let order = vm.currentOrder {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Commande #\(order.orderNumber)").font(KFont.titleLarge.weight(.bold))
                                    .foregroundColor(KameatColors.textPrimary)
                                Spacer()
                                OrderStatusBadge(status: order.status)
                            }
                            if ![.DELIVERED, .CANCELLED].contains(order.status) {
                                KameatButton(title: "Suivre ma commande en temps réel", systemIcon: "location.fill") {
                                    router.push(.orderTracking(orderId: orderId))
                                }
                            }
                            VStack(spacing: 12) {
                                InfoRow(systemIcon: "fork.knife", label: "Restaurant", value: order.restaurantName)
                                InfoRow(systemIcon: "location.fill", label: "Livraison",
                                        value: "\(order.deliveryAddress.street), \(order.deliveryAddress.city)")
                                InfoRow(systemIcon: "creditcard", label: "Paiement",
                                        value: order.paymentMethod.rawValue.replacingOccurrences(of: "_", with: " "))
                            }
                            .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(16)
                    }
                } else {
                    ProgressView().tint(KameatColors.gold).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .task { vm.observeOrder(orderId) }
    }
}
