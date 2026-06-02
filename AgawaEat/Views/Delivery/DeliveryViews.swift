import SwiftUI

// ════════════════════════════════════════════════════════════════════════════
//  Port de DeliveryScreens.kt — Dashboard / Active / Earnings / Registration / Profile
// ════════════════════════════════════════════════════════════════════════════

struct DeliveryDashboardView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = DeliveryViewModel()
    @State private var rejectedIds: Set<String> = []

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    VStack(spacing: 16) {
                        HStack(spacing: 12) {
                            statCard("💰", vm.totalEarnings.asPrice, "Gains totaux", KameatColors.success)
                            statCard("📦", "\(vm.completedDeliveries.count)", "Livraisons totales", KameatColors.info)
                        }
                        if let order = vm.activeDelivery { activeDeliveryCard(order) }
                        withdrawBanner
                        if vm.isOnline { availableSection } else { offlineCard }
                        if !vm.completedDeliveries.isEmpty {
                            SectionHeader(title: "Dernières livraisons", actionText: "Tout voir") { router.push(.deliveryEarnings) }
                            ForEach(vm.completedDeliveries.prefix(5).map { $0 }) { order in completedCard(order) }
                        }
                    }.padding(16)
                }
            }
        }
        .task {
            if let id = auth.user?.id { vm.loadDriverData(id); vm.loadDriverProfile(id) }
        }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Tableau de bord").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                Text("Livreur AGAWA EAT").font(KFont.titleLarge.weight(.black)).foregroundColor(KameatColors.textPrimary)
            }
            Spacer()
            HStack(spacing: 6) {
                Toggle("", isOn: Binding(get: { vm.isOnline }, set: { _ in vm.toggleOnlineStatus() }))
                    .labelsHidden().tint(KameatColors.success)
                Text(vm.isOnline ? "En ligne" : "Hors ligne").font(KFont.labelSmall.weight(.bold))
                    .foregroundColor(vm.isOnline ? KameatColors.success : KameatColors.textTertiary)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(vm.isOnline ? KameatColors.successSubtle : KameatColors.surfaceVariant).clipShape(Capsule())
            Button { auth.signOut(); router.setRoot(.profileSelection) } label: {
                Image(systemName: "rectangle.portrait.and.arrow.right").foregroundColor(KameatColors.textTertiary)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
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

    private func activeDeliveryCard(_ order: Order) -> some View {
        Button { router.push(.activeDelivery(orderId: order.id ?? "")) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text("🔴 Livraison en cours").font(KFont.titleMedium.weight(.black)).foregroundColor(KameatColors.textOnGold)
                Text("#\(order.orderNumber) • \(order.clientName)").font(KFont.bodyMedium).foregroundColor(KameatColors.textOnGold)
                Text("\(order.deliveryAddress.street), \(order.deliveryAddress.city)")
                    .font(KFont.bodySmall).foregroundColor(KameatColors.textOnGold.opacity(0.8))
                HStack {
                    Text("Frais: \(order.deliveryFee.asPrice)").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textOnGold)
                    Spacer()
                    Text("Naviguer").font(KFont.labelMedium.weight(.bold)).foregroundColor(KameatColors.textOnGold)
                    Image(systemName: "chevron.right").foregroundColor(KameatColors.textOnGold)
                }
            }
            .padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient.gold).clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }

    private var withdrawBanner: some View {
        Button { router.push(.withdrawal(userType: "DELIVERY")) } label: {
            HStack(spacing: 12) {
                Image(systemName: "wallet.pass.fill").font(.system(size: 24)).foregroundColor(KameatColors.gold)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Retirer mes gains").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                    Text("\(vm.totalEarnings.asPrice) disponibles").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(KameatColors.textTertiary)
            }
            .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var availableSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Courses disponibles").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            let orders = vm.availableOrders.filter { !rejectedIds.contains($0.id ?? "") }
            if orders.isEmpty {
                VStack(spacing: 4) {
                    Text("🛵").font(.system(size: 32))
                    Text("En attente de courses...").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 120)
                .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                ForEach(orders) { order in availableCard(order) }
            }
        }
    }

    private func availableCard(_ order: Order) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(order.restaurantName).font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                Spacer()
                Text(order.deliveryFee.asPrice).font(KFont.titleSmall.weight(.black)).foregroundColor(KameatColors.gold)
            }
            HStack(spacing: 6) {
                Image(systemName: "location.fill").font(.system(size: 12)).foregroundColor(KameatColors.textTertiary)
                Text("\(order.deliveryAddress.street), \(order.deliveryAddress.city)").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
            }
            HStack(spacing: 8) {
                Button { rejectedIds.insert(order.id ?? "") } label: {
                    Text("Refuser").font(KFont.labelMedium).foregroundColor(KameatColors.error)
                        .frame(height: 40).padding(.horizontal, 16)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(KameatColors.error, lineWidth: 1))
                }.buttonStyle(.plain)
                Button {
                    if let driver = vm.driver {
                        vm.acceptDelivery(order, driver: driver)
                        router.push(.activeDelivery(orderId: order.id ?? ""))
                    }
                } label: {
                    Text("Accepter la course").font(KFont.labelMedium.weight(.bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(KameatColors.success).clipShape(RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
            }
        }
        .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var offlineCard: some View {
        VStack(spacing: 8) {
            Text("💤").font(.system(size: 48))
            Text("Vous êtes hors ligne").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
            Text("Activez votre statut pour recevoir des courses").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func completedCard(_ order: Order) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(KameatColors.successSubtle).frame(width: 40, height: 40)
                Image(systemName: "checkmark").foregroundColor(KameatColors.success)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(order.restaurantName).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                Text("#\(order.orderNumber)").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
            }
            Spacer()
            Text("+\(order.deliveryFee.asPrice)").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.success)
        }
        .padding(14).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

// ── Active Delivery ─────────────────────────────────────────────────────────────
struct ActiveDeliveryView: View {
    let orderId: String
    @EnvironmentObject var router: AppRouter
    @StateObject private var orderVM = OrderViewModel()
    @StateObject private var deliveryVM = DeliveryViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Livraison en cours 🛵", onBack: { router.pop() })
                if let order = orderVM.currentOrder {
                    ScrollView {
                        VStack(spacing: 16) {
                            Button { navigate(order) } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: "map.fill").font(.system(size: 48)).foregroundColor(KameatColors.gold)
                                    Text("Lancer la navigation GPS").font(KFont.titleMedium.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                                    Text("Ouvrir dans Plans").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 250)
                                .background(KameatColors.surfaceVariant).clipShape(RoundedRectangle(cornerRadius: 20))
                            }
                            .buttonStyle(.plain)

                            VStack(spacing: 10) {
                                Text("Commande #\(order.orderNumber)").font(KFont.titleSmall.weight(.bold))
                                    .foregroundColor(KameatColors.textPrimary).frame(maxWidth: .infinity, alignment: .leading)
                                Divider().background(KameatColors.divider)
                                InfoRow(systemIcon: "fork.knife", label: "Retirer chez", value: order.restaurantName)
                                InfoRow(systemIcon: "location.fill", label: "Livrer à", value: "\(order.deliveryAddress.street), \(order.deliveryAddress.city)")
                                InfoRow(systemIcon: "person.fill", label: "Client", value: order.clientName)
                                InfoRow(systemIcon: "phone.fill", label: "Téléphone", value: order.clientPhone)
                                InfoRow(systemIcon: "eurosign.circle", label: "Gains", value: order.deliveryFee.asPrice)
                            }
                            .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))

                            HStack(spacing: 12) {
                                Button { dial(order.clientPhone) } label: {
                                    HStack { Image(systemName: "phone.fill"); Text("Appeler").font(KFont.labelLarge.weight(.bold)) }
                                        .foregroundColor(KameatColors.gold).frame(maxWidth: .infinity).frame(height: 54)
                                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(KameatColors.gold, lineWidth: 1.5))
                                }.buttonStyle(.plain)
                                KameatButton(title: "Livré ✓") {
                                    deliveryVM.markDelivered(orderId)
                                    router.pop()
                                }
                            }
                        }.padding(16)
                    }
                } else {
                    ProgressView().tint(KameatColors.gold).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .task { orderVM.observeOrder(orderId) }
    }

    private func navigate(_ order: Order) {
        let lat = order.deliveryAddress.latitude, lng = order.deliveryAddress.longitude
        if let url = URL(string: "http://maps.apple.com/?daddr=\(lat),\(lng)") { UIApplication.shared.open(url) }
    }
    private func dial(_ phone: String) {
        if let url = URL(string: "tel://\(phone.filter { $0.isNumber || $0 == "+" })") { UIApplication.shared.open(url) }
    }
}

// ── Earnings ────────────────────────────────────────────────────────────────────
struct DeliveryEarningsView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = DeliveryViewModel()

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mes gains 💰", onBack: { router.pop() })
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 8) {
                            Text("Gains totaux").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                            Text(vm.totalEarnings.asPrice).font(KFont.displaySmall.weight(.black)).foregroundColor(KameatColors.gold)
                            HStack(spacing: 24) {
                                miniStat("\(vm.completedDeliveries.count)", "Livraisons", KameatColors.textPrimary)
                                miniStat("0,00€", "Aujourd'hui", KameatColors.textPrimary)
                                miniStat("0%", "Commission", KameatColors.success)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(24)
                        .background(LinearGradient(colors: [KameatColors.surface, KameatColors.background], startPoint: .top, endPoint: .bottom))

                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(KameatColors.success)
                            Text("AGAWA EAT ne prend aucune commission. Vous gardez 100% de vos frais de livraison !")
                                .font(KFont.bodySmall).foregroundColor(KameatColors.success)
                        }
                        .padding(12).background(KameatColors.successSubtle).clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("Historique des courses").font(KFont.titleMedium.weight(.bold))
                            .foregroundColor(KameatColors.textPrimary).frame(maxWidth: .infinity, alignment: .leading)

                        if vm.completedDeliveries.isEmpty {
                            Text("Aucune course pour le moment").font(KFont.bodyMedium).foregroundColor(KameatColors.textTertiary)
                                .frame(maxWidth: .infinity, minHeight: 120)
                        } else {
                            ForEach(vm.completedDeliveries) { order in
                                HStack(spacing: 12) {
                                    ZStack { Circle().fill(KameatColors.successSubtle).frame(width: 40, height: 40)
                                        Image(systemName: "checkmark").foregroundColor(KameatColors.success) }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(order.restaurantName).font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                                        Text("#\(order.orderNumber)").font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
                                    }
                                    Spacer()
                                    Text("+\(order.deliveryFee.asPrice)").font(KFont.bodyMedium.weight(.bold)).foregroundColor(KameatColors.success)
                                }
                                .padding(14).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                    }.padding(.bottom, 16)
                }
            }
        }
        .task { if let id = auth.user?.id { vm.loadDriverData(id) } }
    }

    private func miniStat(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value).font(KFont.titleLarge.weight(.black)).foregroundColor(color)
            Text(label).font(KFont.bodySmall).foregroundColor(KameatColors.textSecondary)
        }
    }
}

// ── Registration ────────────────────────────────────────────────────────────────
struct DeliveryRegistrationView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var vm = DeliveryViewModel()

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var vehicleType: VehicleType = .BIKE
    @State private var vehiclePlate = ""
    @State private var idDocUrl = ""

    private let vehicles: [(VehicleType, String)] = [
        (.BIKE, "🚴 Vélo"), (.SCOOTER, "🛵 Scooter"), (.CAR, "🚗 Voiture"), (.ON_FOOT, "🚶 À pied")
    ]

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Devenir livreur", onBack: { router.pop() })
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("💎 Avantages Livreur AGAWA EAT").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.gold)
                            ForEach(["✓ 0% de commission sur vos courses",
                                     "✓ Vous gardez 100% des frais de livraison",
                                     "✓ Planning flexible — travaillez quand vous voulez",
                                     "✓ Paiement rapide sur votre compte"], id: \.self) {
                                Text($0).font(KFont.bodySmall).foregroundColor(KameatColors.textPrimary)
                            }
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                        .background(KameatColors.goldSubtle).clipShape(RoundedRectangle(cornerRadius: 12))

                        KameatTextField(label: "Prénom", text: $firstName, systemIcon: "person")
                        KameatTextField(label: "Nom", text: $lastName, systemIcon: "person")
                        KameatTextField(label: "Téléphone", text: $phone, systemIcon: "phone", keyboard: .phonePad)

                        Text("Type de véhicule").font(KFont.bodyMedium.weight(.semibold)).foregroundColor(KameatColors.textPrimary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(vehicles, id: \.0) { type, label in
                                    Button { vehicleType = type } label: {
                                        Text(label).font(KFont.labelSmall)
                                            .foregroundColor(vehicleType == type ? KameatColors.textOnGold : KameatColors.textSecondary)
                                            .padding(.horizontal, 12).padding(.vertical, 8)
                                            .background(vehicleType == type ? KameatColors.gold : KameatColors.surfaceVariant)
                                            .clipShape(Capsule())
                                    }.buttonStyle(.plain)
                                }
                            }
                        }

                        if vehicleType != .ON_FOOT {
                            KameatTextField(label: "Immatriculation du véhicule", text: $vehiclePlate, systemIcon: "car")
                        }

                        Text("Pièce d'identité (obligatoire)").font(KFont.titleSmall.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                        ImagePicker(folder: "id_documents/\(auth.currentUserUid ?? "temp")",
                                    label: "📄 Carte d'identité ou passeport", imageUrl: $idDocUrl)

                        if let error = vm.error { Text(error).font(KFont.bodySmall).foregroundColor(KameatColors.error) }

                        KameatButton(title: "Rejoindre AGAWA EAT", isLoading: vm.isLoading,
                                     enabled: !firstName.isEmpty && !lastName.isEmpty && !phone.isEmpty && !idDocUrl.isEmpty) { register() }
                    }.padding(16)
                }
            }
        }
    }

    private func register() {
        var driver = DeliveryDriver()
        driver.firstName = firstName
        driver.lastName = lastName
        driver.phone = phone
        driver.idDocumentUrl = idDocUrl
        driver.vehicleType = vehicleType
        driver.vehiclePlate = vehiclePlate
        driver.verificationStatus = .PENDING
        driver.status = .OFFLINE
        vm.registerDriver(driver) { success in if success { router.pop() } }
    }
}

// ── Profile ─────────────────────────────────────────────────────────────────────
struct DeliveryProfileView: View {
    @EnvironmentObject var router: AppRouter
    @EnvironmentObject var auth: AuthViewModel

    var body: some View {
        ZStack {
            KameatColors.background.ignoresSafeArea()
            VStack(spacing: 0) {
                KameatHeader(title: "Mon profil livreur", onBack: { router.pop() })
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 12) {
                            ZStack {
                                Circle().fill(KameatColors.goldSubtle).frame(width: 80, height: 80)
                                    .overlay(Circle().stroke(KameatColors.gold, lineWidth: 2))
                                Text("🛵").font(.system(size: 32))
                            }
                            Text(auth.user?.displayName ?? "Livreur").font(KFont.titleLarge.weight(.bold)).foregroundColor(KameatColors.textPrimary)
                            Text(auth.user?.phone ?? "").font(KFont.bodyMedium).foregroundColor(KameatColors.textSecondary)
                            Text("✓ Vérifié").font(KFont.labelMedium.weight(.semibold)).foregroundColor(KameatColors.success)
                                .padding(.horizontal, 16).padding(.vertical, 6)
                                .background(KameatColors.successSubtle).clipShape(Capsule())
                        }
                        .frame(maxWidth: .infinity).padding(24)
                        .background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 20))

                        VStack(spacing: 12) {
                            InfoRow(systemIcon: "envelope", label: "Email", value: auth.user?.email ?? "-")
                            InfoRow(systemIcon: "phone", label: "Téléphone", value: auth.user?.phone ?? "-")
                        }
                        .padding(16).background(KameatColors.surface).clipShape(RoundedRectangle(cornerRadius: 16))

                        Button { auth.signOut(); router.setRoot(.profileSelection) } label: {
                            HStack(spacing: 16) {
                                Image(systemName: "rectangle.portrait.and.arrow.right").foregroundColor(KameatColors.error)
                                Text("Déconnexion").font(KFont.bodyMedium).foregroundColor(KameatColors.error)
                                Spacer()
                            }
                            .padding(16)
                        }.buttonStyle(.plain)
                    }.padding(16)
                }
            }
        }
    }
}
