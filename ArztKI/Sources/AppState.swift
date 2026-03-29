import Foundation
import StoreKit

@MainActor
final class AppState: ObservableObject {
    @Published var profile: UserProfile
    @Published var onboardingCompleted: Bool
    @Published private(set) var freeSuccessfulExperiences: Int
    @Published private(set) var hasDismissedSoftPaywall: Bool
    @Published var activePaywall: ActivePaywall?

    private enum Keys {
        static let profile = "arztki.profile"
        static let onboardingCompleted = "arztki.onboardingCompleted"
        static let freeSuccessfulExperiences = "arztki.freeSuccessfulExperiences"
        static let softPaywallDismissed = "arztki.softPaywallDismissed"
    }

    init() {
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: Keys.profile),
           let decoded = try? JSONDecoder().decode(UserProfile.self, from: data) {
            profile = decoded
        } else {
            profile = .defaultAdult
        }
        onboardingCompleted = defaults.bool(forKey: Keys.onboardingCompleted)
        freeSuccessfulExperiences = defaults.integer(forKey: Keys.freeSuccessfulExperiences)
        hasDismissedSoftPaywall = defaults.bool(forKey: Keys.softPaywallDismissed)
    }

    var hasCompletedFirstExperience: Bool {
        freeSuccessfulExperiences > 0
    }

    func completeOnboarding(with profile: UserProfile) {
        self.profile = profile
        onboardingCompleted = true
        persist()
    }

    func updateProfile(_ profile: UserProfile) {
        self.profile = profile
        persist()
    }

    func noteSuccessfulCoreExperience() {
        guard freeSuccessfulExperiences == 0 else { return }
        freeSuccessfulExperiences = 1
        persist()
    }

    @discardableResult
    func requestPremiumAccessIfNeeded(for context: PaywallContext, hasPremiumAccess: Bool) -> Bool {
        guard !hasPremiumAccess else { return true }
        guard hasCompletedFirstExperience else { return true }

        presentPaywall(
            for: context,
            preferredStyle: hasDismissedSoftPaywall ? .fullScreen : .sheet
        )
        return false
    }

    func presentPaywall(for context: PaywallContext, preferredStyle: PaywallPresentationStyle = .sheet) {
        activePaywall = ActivePaywall(context: context, style: preferredStyle)
    }

    func dismissPresentedPaywall() {
        if activePaywall?.style == .sheet {
            hasDismissedSoftPaywall = true
            persist()
        }
        activePaywall = nil
    }

    func clearPaywallAfterUnlock() {
        activePaywall = nil
        hasDismissedSoftPaywall = false
        persist()
    }

    func reset() {
        profile = .defaultAdult
        onboardingCompleted = false
        freeSuccessfulExperiences = 0
        hasDismissedSoftPaywall = false
        activePaywall = nil
        persist()
    }

    private func persist() {
        let defaults = UserDefaults.standard
        defaults.set(onboardingCompleted, forKey: Keys.onboardingCompleted)
        defaults.set(freeSuccessfulExperiences, forKey: Keys.freeSuccessfulExperiences)
        defaults.set(hasDismissedSoftPaywall, forKey: Keys.softPaywallDismissed)
        if let data = try? JSONEncoder().encode(profile) {
            defaults.set(data, forKey: Keys.profile)
        }
    }
}

@MainActor
final class SubscriptionManager: ObservableObject {
    @Published var products: [Product] = []
    @Published var selectedProductID: String = AppConfig.yearlyProductID
    @Published private(set) var hasPremiumAccess = false
    @Published private(set) var isTestModeEnabled: Bool
    @Published var isLoading = false
    @Published var errorMessage: String?

    private enum Keys {
        static let testMode = "arztki.testmode"
    }

    private var updatesTask: Task<Void, Never>?

    var allowsTestModeControls: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    let fallbackPlans: [PaywallPlan] = [
        PaywallPlan(
            id: AppConfig.yearlyProductID,
            title: "Jährlich",
            subtitle: "Am günstigsten pro Monat",
            priceText: "39,99 €/Jahr",
            badge: "Beliebt",
            footnote: "Jederzeit im App Store kündbar."
        ),
        PaywallPlan(
            id: AppConfig.monthlyProductID,
            title: "Monatlich",
            subtitle: "Flexibel kündbar",
            priceText: "6,99 €/Monat",
            badge: nil,
            footnote: "Jederzeit im App Store kündbar."
        )
    ]

    var hasAccess: Bool {
        hasPremiumAccess || (allowsTestModeControls && isTestModeEnabled)
    }

    var accessBadgeText: String {
        if hasPremiumAccess { return "Premium aktiv" }
        if allowsTestModeControls && isTestModeEnabled { return "Testmodus aktiv" }
        return "Premium inaktiv"
    }

    init() {
        let allowsTestModeControls: Bool
        #if DEBUG
        allowsTestModeControls = true
        #else
        allowsTestModeControls = false
        #endif

        isTestModeEnabled = allowsTestModeControls && UserDefaults.standard.bool(forKey: Keys.testMode)

        updatesTask = Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await self?.refreshEntitlements()
                await transaction.finish()
            }
        }

        Task {
            await refreshEntitlements()
            await loadProducts()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    var paywallPlans: [PaywallPlan] {
        guard !products.isEmpty else { return fallbackPlans }

        let mapped = products.map { product in
            PaywallPlan(
                id: product.id,
                title: title(for: product.id),
                subtitle: subtitle(for: product.id),
                priceText: product.displayPrice,
                badge: product.id == AppConfig.yearlyProductID ? "Beliebt" : nil,
                footnote: "Jederzeit im App Store kündbar."
            )
        }

        return mapped.sorted { lhs, rhs in
            score(for: lhs.id) > score(for: rhs.id)
        }
    }

    func loadProducts() async {
        do {
            let fetched = try await Product.products(for: AppConfig.productIDs)
            products = fetched.sorted { score(for: $0.id) > score(for: $1.id) }
            errorMessage = products.isEmpty ? "In-App-Käufe konnten gerade nicht geladen werden." : nil
            if let first = products.first(where: { $0.id == selectedProductID }) ?? products.first {
                selectedProductID = first.id
            }
        } catch {
            errorMessage = "In-App-Käufe konnten gerade nicht geladen werden."
        }
    }

    func refreshEntitlements() async {
        var entitled = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard AppConfig.productIDs.contains(transaction.productID) else { continue }
            guard transaction.revocationDate == nil else { continue }
            entitled = true
        }

        hasPremiumAccess = entitled
    }

    func purchaseSelected() async {
        guard let product = products.first(where: { $0.id == selectedProductID }) else {
            errorMessage = "Das ausgewählte Angebot ist gerade nicht verfügbar."
            return
        }

        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    hasPremiumAccess = true
                    isTestModeEnabled = false
                    persistTestMode()
                    Experience.success()
                    await refreshEntitlements()
                    await transaction.finish()
                case .unverified:
                    errorMessage = "Der Kauf konnte nicht verifiziert werden."
                    Experience.warning()
                }
            case .pending:
                errorMessage = "Der Kauf ist noch ausstehend."
            case .userCancelled:
                break
            @unknown default:
                errorMessage = "Unbekannter Kaufstatus."
                Experience.warning()
            }
        } catch {
            errorMessage = error.localizedDescription
            Experience.warning()
        }
    }

    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if hasPremiumAccess {
                isTestModeEnabled = false
                persistTestMode()
                Experience.success()
            }
        } catch {
            errorMessage = "Wiederherstellen fehlgeschlagen: \(error.localizedDescription)"
            Experience.warning()
        }
    }

    func enableTestMode() {
        guard allowsTestModeControls else { return }
        isTestModeEnabled = true
        errorMessage = nil
        persistTestMode()
        Experience.success()
    }

    func disableTestMode() {
        guard allowsTestModeControls else { return }
        isTestModeEnabled = false
        persistTestMode()
        Experience.tap()
    }

    private func persistTestMode() {
        UserDefaults.standard.set(isTestModeEnabled, forKey: Keys.testMode)
    }

    private func title(for id: String) -> String {
        if id == AppConfig.yearlyProductID { return "Jährlich" }
        if id == AppConfig.monthlyProductID { return "Monatlich" }
        return "Premium"
    }

    private func subtitle(for id: String) -> String {
        if id == AppConfig.yearlyProductID { return "Mehr sparen bei voller Nutzung" }
        if id == AppConfig.monthlyProductID { return "Flexibel starten" }
        return "Premium-Zugang"
    }

    private func score(for id: String) -> Int {
        if id == AppConfig.yearlyProductID { return 2 }
        if id == AppConfig.monthlyProductID { return 1 }
        return 0
    }
}
