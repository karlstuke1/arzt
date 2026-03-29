import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    let context: PaywallContext
    let presentationStyle: PaywallPresentationStyle

    private var selectedPlan: PaywallPlan? {
        subscriptionManager.paywallPlans.first(where: { $0.id == subscriptionManager.selectedProductID })
            ?? subscriptionManager.paywallPlans.first
    }

    private var canPurchaseSelectedPlan: Bool {
        !subscriptionManager.products.isEmpty && selectedPlan != nil
    }

    private var isCompactPresentation: Bool {
        presentationStyle == .sheet
    }

    var body: some View {
        ZStack {
            AppBackground(style: .paywall)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: isCompactPresentation ? 18 : 20) {
                    header

                    VStack(spacing: 12) {
                        BenefitCard(
                            icon: "camera.viewfinder",
                            title: "Foto aufnehmen oder hochladen",
                            subtitle: "Sichtbare Hinweise, mögliche Einordnung und nächste Schritte auf einen Blick."
                        )
                        BenefitCard(
                            icon: "bubble.left.and.text.bubble.right",
                            title: "Fragen stellen – auch mit Bild",
                            subtitle: "Schreibe kurz, was dir Sorge macht, und ergänze bei Bedarf direkt ein Foto."
                        )
                        BenefitCard(
                            icon: "person.crop.square.filled.and.at.rectangle",
                            title: "Auf dein Profil abgestimmt",
                            subtitle: "Alter, Fokus und Gesundheitskontext fließen in die Einordnung ein."
                        )
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Wähle deinen Zugang")
                            .font(.headline)
                            .foregroundStyle(.white)

                        ForEach(subscriptionManager.paywallPlans) { plan in
                            PaywallPlanCard(
                                plan: plan,
                                isSelected: subscriptionManager.selectedProductID == plan.id
                            ) {
                                Experience.tap()
                                subscriptionManager.selectedProductID = plan.id
                            }
                        }
                    }
                    .glassCard(padding: 20)

                    VStack(spacing: 12) {
                        PrimaryCTAButton(
                            title: subscriptionManager.isLoading ? "Wird verarbeitet …" : ctaTitle,
                            icon: "sparkles",
                            isLoading: subscriptionManager.isLoading
                        ) {
                            Task { await subscriptionManager.purchaseSelected() }
                        }
                        .disabled(subscriptionManager.isLoading || !canPurchaseSelectedPlan)
                        .opacity(subscriptionManager.isLoading || !canPurchaseSelectedPlan ? 0.6 : 1)

                        SecondaryCTAButton(title: "Käufe wiederherstellen", icon: "arrow.clockwise") {
                            Task { await subscriptionManager.restorePurchases() }
                        }

                        #if DEBUG
                        Button("Für den Test überspringen") {
                            subscriptionManager.enableTestMode()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.82))
                        .buttonStyle(PressScaleButtonStyle())
                        #endif

                        Text(selectedPlan?.footnote ?? "Jederzeit im App Store kündbar.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.58))
                    }

                    if let errorMessage = subscriptionManager.errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(Theme.warning)
                            .padding(.vertical, 6)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, isCompactPresentation ? 10 : 18)
                .padding(.bottom, 18)
            }
        }
        .interactiveDismissDisabled(subscriptionManager.isLoading)
        .presentationDragIndicator(presentationStyle == .sheet ? .visible : .hidden)
        .task {
            if subscriptionManager.products.isEmpty && !subscriptionManager.isLoading {
                await subscriptionManager.loadProducts()
            }
        }
        .onChange(of: subscriptionManager.hasAccess) { _, hasAccess in
            guard hasAccess else { return }
            appState.clearPaywallAfterUnlock()
            dismiss()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        HeroPill(icon: context.icon, text: appState.profile.mainGoal.rawValue)
                        HeroPill(icon: "brain.head.profile", text: appState.profile.responseStyle.rawValue)
                    }

                    Text("Alles freischalten")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)

                    Text("Chat, Foto-Upload und direkte Kamera in einer App – abgestimmt auf deine Angaben.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                }

                Spacer(minLength: 12)

                Button {
                    closePaywall()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.84))
                        .padding(12)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
        .glassCard(padding: 22, cornerRadius: 28)
    }

    private var ctaTitle: String {
        if let plan = selectedPlan {
            return "Weiter mit \(plan.title)"
        }
        return "Premium freischalten"
    }

    private func closePaywall() {
        appState.dismissPresentedPaywall()
        dismiss()
    }
}

private struct BenefitCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.primary.opacity(0.16))
                    .frame(width: 54, height: 54)
                Image(systemName: icon)
                    .foregroundStyle(Theme.primary)
                    .font(.title3)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
            }
            Spacer()
        }
        .glassCard(padding: 16, cornerRadius: 22)
    }
}

private struct PaywallPlanCard: View {
    let plan: PaywallPlan
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(plan.title)
                            .font(.headline)
                            .foregroundStyle(.white)
                        if let badge = plan.badge {
                            Text(badge)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Theme.primary))
                        }
                    }
                    Text(plan.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                    Text(plan.priceText)
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(isSelected ? Theme.primary : .white.opacity(0.42))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(isSelected ? Theme.primary.opacity(0.12) : Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isSelected ? Theme.primary.opacity(0.85) : Color.white.opacity(0.10), lineWidth: 1.2)
                    )
            )
        }
        .buttonStyle(PressScaleButtonStyle())
        .animation(.spring(response: 0.26, dampingFraction: 0.88), value: isSelected)
    }
}
