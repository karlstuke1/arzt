import SwiftUI

@main
struct ArztKIApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var subscriptionManager = SubscriptionManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(subscriptionManager)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    var body: some View {
        Group {
            if !appState.onboardingCompleted {
                OnboardingFlowView()
            } else {
                HomeTabView()
                    .sheet(item: softPaywallBinding, onDismiss: { appState.dismissPresentedPaywall() }) { activePaywall in
                        PaywallView(context: activePaywall.context, presentationStyle: activePaywall.style)
                    }
                    .fullScreenCover(item: fullScreenPaywallBinding, onDismiss: { appState.dismissPresentedPaywall() }) { activePaywall in
                        PaywallView(context: activePaywall.context, presentationStyle: activePaywall.style)
                    }
                    .onChange(of: subscriptionManager.hasAccess) { _, hasAccess in
                        guard hasAccess else { return }
                        appState.clearPaywallAfterUnlock()
                    }
            }
        }
    }

    private var softPaywallBinding: Binding<ActivePaywall?> {
        Binding {
            guard let activePaywall = appState.activePaywall, activePaywall.style == .sheet else { return nil }
            return activePaywall
        } set: { newValue in
            if newValue == nil {
                appState.dismissPresentedPaywall()
            }
        }
    }

    private var fullScreenPaywallBinding: Binding<ActivePaywall?> {
        Binding {
            guard let activePaywall = appState.activePaywall, activePaywall.style == .fullScreen else { return nil }
            return activePaywall
        } set: { newValue in
            if newValue == nil {
                appState.dismissPresentedPaywall()
            }
        }
    }
}
