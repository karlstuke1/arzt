import SwiftUI

enum OnboardingDirection {
    case forward
    case backward

    var insertionEdge: Edge {
        switch self {
        case .forward: return .trailing
        case .backward: return .leading
        }
    }

    var removalEdge: Edge {
        switch self {
        case .forward: return .leading
        case .backward: return .trailing
        }
    }
}

@MainActor
final class OnboardingViewModel: ObservableObject {
    @Published var draft = UserProfile.defaultAdult
    @Published var currentStep = 0
    @Published var acceptedSafety = false
    @Published private(set) var direction: OnboardingDirection = .forward

    let totalSteps = 5

    var stepTitle: String {
        switch currentStep {
        case 0: return "Willkommen"
        case 1: return "Dein Profil"
        case 2: return "Fokus"
        case 3: return "Kontext"
        case 4: return "Dein Ziel"
        default: return "Willkommen"
        }
    }

    var stepSubtitle: String {
        switch currentStep {
        case 0:
            return "Richte Arzt KI in unter einer Minute auf dich ein."
        case 1:
            return "Ein paar Angaben machen Antworten und Fotoeinschätzungen passender."
        case 2:
            return "Wähle aus, bei welchen Themen du Arzt KI am häufigsten nutzen willst."
        case 3:
            return "Relevante Vorerkrankungen, Medikamente und Allergien helfen bei der Einordnung."
        case 4:
            return "Sag uns, wie du Antworten am liebsten lesen möchtest."
        default:
            return "Richte Arzt KI in unter einer Minute auf dich ein."
        }
    }

    var canContinue: Bool {
        switch currentStep {
        case 0:
            return acceptedSafety
        case 1:
            return draft.age >= 18
        case 2:
            return !draft.focusAreas.isEmpty
        default:
            return true
        }
    }

    func next() {
        guard currentStep < totalSteps - 1, canContinue else { return }
        direction = .forward
        Experience.advance()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) {
            currentStep += 1
        }
    }

    func back() {
        guard currentStep > 0 else { return }
        direction = .backward
        Experience.tap()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) {
            currentStep -= 1
        }
    }

    func adjustAge(by delta: Int) {
        let oldValue = draft.age
        draft.age = min(90, max(18, draft.age + delta))
        if draft.age != oldValue {
            Experience.tap()
        }
    }

    func setSexAtBirth(_ value: SexAtBirth) {
        draft.sexAtBirth = value
        if value != .weiblich {
            draft.pregnancyStatus = .nichtRelevant
        }
        Experience.tap()
    }

    func setPregnancyStatus(_ value: PregnancyStatus) {
        draft.pregnancyStatus = value
        Experience.tap()
    }

    func toggleFocus(_ area: FocusArea) {
        draft.focusAreas.togglePresence(area)
        Experience.tap()
    }

    func toggleCondition(_ condition: HealthCondition) {
        draft.conditions.togglePresence(condition)
        Experience.tap()
    }

    func setGoal(_ goal: MainGoal) {
        draft.mainGoal = goal
        Experience.tap()
    }

    func setResponseStyle(_ style: ResponseStyle) {
        draft.responseStyle = style
        Experience.tap()
    }
}

struct OnboardingFlowView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var vm = OnboardingViewModel()

    var body: some View {
        ZStack {
            AppBackground(style: .onboarding)
            OnboardingAmbientLayer(step: vm.currentStep)

            VStack(spacing: 18) {
                header

                ZStack {
                    switch vm.currentStep {
                    case 0:
                        WelcomeStepView(vm: vm)
                    case 1:
                        ProfileBasicsStepView(vm: vm)
                    case 2:
                        FocusAreasStepView(vm: vm)
                    case 3:
                        HealthContextStepView(vm: vm)
                    case 4:
                        GoalStepView(vm: vm)
                    default:
                        EmptyView()
                    }
                }
                .id(vm.currentStep)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: vm.direction.insertionEdge).combined(with: .opacity).combined(with: .scale(scale: 0.985)),
                        removal: .move(edge: vm.direction.removalEdge).combined(with: .opacity)
                    )
                )
                .animation(.spring(response: 0.42, dampingFraction: 0.88), value: vm.currentStep)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 22)

                footer
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Arzt KI")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                    Text("Schritt \(vm.currentStep + 1) von \(vm.totalSteps)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.72))
                }
                Spacer()
                HeroPill(icon: "sparkles", text: vm.stepTitle)
            }

            Text(vm.stepSubtitle)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.76))

            ProgressCapsules(current: vm.currentStep, total: vm.totalSteps)
        }
        .padding(.horizontal, 22)
        .padding(.top, 18)
    }

    private var footer: some View {
        VStack(spacing: 12) {
            PrimaryCTAButton(
                title: vm.currentStep == vm.totalSteps - 1 ? "Weiter zur App" : (vm.currentStep == 0 ? "Los geht's" : "Weiter"),
                icon: "arrow.right"
            ) {
                if vm.currentStep == vm.totalSteps - 1 {
                    Experience.success()
                    appState.completeOnboarding(with: vm.draft)
                } else {
                    vm.next()
                }
            }
            .opacity(vm.canContinue ? 1 : 0.45)
            .disabled(!vm.canContinue)

            if vm.currentStep > 0 {
                Button("Zurück") {
                    vm.back()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))
                .buttonStyle(PressScaleButtonStyle())
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 20)
    }
}

private struct WelcomeStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                WelcomeShowcaseCard()

                VStack(spacing: 12) {
                    FeatureBullet(
                        icon: "camera.viewfinder",
                        title: "Foto direkt aufnehmen oder hochladen",
                        subtitle: "Hilfreich bei Haut, Gesicht, Wunden, Augen, Muttermalen und anderen sichtbaren Auffälligkeiten."
                    )
                    FeatureBullet(
                        icon: "bubble.left.and.bubble.right",
                        title: "Fragen stellen – auch mit Bild",
                        subtitle: "Beschreibe kurz, was dir Sorgen macht, und ergänze bei Bedarf ein Foto für mehr Kontext."
                    )
                    FeatureBullet(
                        icon: "person.crop.circle.badge.checkmark",
                        title: "Persönlicher durch dein Profil",
                        subtitle: "Antworten richten sich nach deinem Alter, Fokus und Gesundheitskontext."
                    )
                }
                .glassCard(padding: 20)

                VStack(alignment: .leading, spacing: 14) {
                    Text("Wichtig vor dem Start")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text("Arzt KI ersetzt keine Ärztin, keinen Arzt und keine Notfallversorgung. Bei Atemnot, Brustschmerz, Lähmung, schwerer Blutung, Bewusstseinsstörung, Augen-Notfällen oder schwerer allergischer Reaktion sofort 112.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                    Toggle(isOn: $vm.acceptedSafety) {
                        Text("Ich habe verstanden, dass Arzt KI nur eine vorsichtige Ersteinschätzung liefert.")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                    .tint(Theme.primary)
                    .onChange(of: vm.acceptedSafety) { _ in
                        Experience.tap()
                    }
                }
                .glassCard(padding: 20)
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }
}

private struct ProfileBasicsStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                AgeRingCard(age: vm.draft.age) {
                    vm.adjustAge(by: -1)
                } increment: {
                    vm.adjustAge(by: 1)
                }

                InfoSurface(title: "Geburtsgeschlecht") {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(SexAtBirth.allCases) { sex in
                            SelectableTile(
                                title: sex.rawValue,
                                subtitle: sex == .keineAngabe ? "Optional" : nil,
                                icon: sex.icon,
                                selected: vm.draft.sexAtBirth == sex
                            ) {
                                vm.setSexAtBirth(sex)
                            }
                        }
                    }
                }

                if vm.draft.sexAtBirth == .weiblich {
                    InfoSurface(title: "Schwangerschaft relevant?") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
                            ForEach(PregnancyStatus.allCases) { status in
                                SelectableChip(title: status.rawValue, selected: vm.draft.pregnancyStatus == status) {
                                    vm.setPregnancyStatus(status)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }
}

private struct FocusAreasStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Wobei möchtest du Arzt KI am ehesten nutzen?")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.white)
                    Spacer()
                    HeroPill(icon: "checkmark.circle.fill", text: "\(vm.draft.focusAreas.count) gewählt")
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(FocusArea.allCases) { area in
                        SelectableTile(
                            title: area.rawValue,
                            subtitle: subtitle(for: area),
                            icon: area.icon,
                            selected: vm.draft.focusAreas.contains(area)
                        ) {
                            vm.toggleFocus(area)
                        }
                    }
                }
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }

    private func subtitle(for area: FocusArea) -> String {
        switch area {
        case .haut: return "Rötungen, Ausschlag, Reizungen oder Flecken"
        case .gesicht: return "Hautbild, Schwellung, Reizung oder auffällige Stellen"
        case .auge: return "Rötung, Lid, sichtbare Veränderung im Augenbereich"
        case .mund: return "Lippen, Mundwinkel, sichtbare Stellen im Mundbereich"
        case .haare: return "Kopfhaut, Schuppen, Haaransatz oder kahle Stellen"
        case .haende: return "Nägel, Ausschläge, Schwellungen oder trockene Haut"
        case .fuesse: return "Blasen, Druckstellen, Hautveränderungen oder Nägel"
        case .muttermale: return "Veränderung von Größe, Farbe oder Rand"
        case .wunden: return "Heilung, Rötung, Schorf oder mögliche Entzündung"
        case .intim: return "Besonders sensibel – nur wenn du dich damit wohlfühlst"
        }
    }
}

private struct HealthContextStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                InfoSurface(title: "Relevante Vorerkrankungen") {
                    FlexibleConditionCloud(selected: vm.draft.conditions) { condition in
                        vm.toggleCondition(condition)
                    }
                }

                InfoSurface(title: "Regelmäßige Medikamente") {
                    InputTextArea(
                        text: $vm.draft.medications,
                        placeholder: "z. B. Blutdruckmittel, Kortison, Isotretinoin …"
                    )
                }

                InfoSurface(title: "Allergien") {
                    InputTextArea(
                        text: $vm.draft.allergies,
                        placeholder: "z. B. Penicillin, Pollen, bestimmte Cremes oder Kosmetikprodukte …"
                    )
                }
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }
}

private struct GoalStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 12)]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                InfoSurface(title: "Was ist dir am wichtigsten?") {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(MainGoal.allCases) { goal in
                            SelectableTile(
                                title: goal.rawValue,
                                subtitle: goal.subtitle,
                                icon: goal.icon,
                                selected: vm.draft.mainGoal == goal
                            ) {
                                vm.setGoal(goal)
                            }
                        }
                    }
                }

                InfoSurface(title: "Wie sollen Antworten klingen?") {
                    VStack(spacing: 12) {
                        ForEach(ResponseStyle.allCases) { style in
                            SelectableTile(
                                title: style.rawValue,
                                subtitle: style.subtitle,
                                icon: icon(for: style),
                                selected: vm.draft.responseStyle == style
                            ) {
                                vm.setResponseStyle(style)
                            }
                        }
                    }
                }
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }

    private func icon(for style: ResponseStyle) -> String {
        switch style {
        case .kurzKlar: return "bolt.fill"
        case .ausgewogen: return "line.3.horizontal.decrease.circle"
        case .beruhigend: return "heart.text.square"
        }
    }
}

private struct SummaryStepView: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Dein Profil ist bereit")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                    Text("So starten deine Antworten direkt persönlicher und passender für deine Anliegen.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.74))
                }

                VStack(spacing: 12) {
                    ForEach(vm.draft.summaryRows, id: \.self) { row in
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(row.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.72))
                                Text(row.value)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                        )
                    }
                }
                .glassCard(padding: 20)

                InfoSurface(title: "Direkt danach möglich") {
                    VStack(alignment: .leading, spacing: 12) {
                        FeatureBullet(icon: "bubble.left.and.bubble.right", title: "Fragen stellen", subtitle: "Beschwerden kurz beschreiben und gezielte Rückfragen erhalten.")
                        FeatureBullet(icon: "photo.on.rectangle.angled", title: "Fotos ergänzen", subtitle: "Bilder aus der Galerie hochladen oder direkt im Chat mitgeben.")
                        FeatureBullet(icon: "camera.aperture", title: "Direkt mit Kamera", subtitle: "Schnell ein Foto aufnehmen und direkt vorsichtig einordnen lassen.")
                    }
                }
            }
            .padding(.bottom, 8)
            .liftIn()
        }
    }
}

private struct WelcomeShowcaseCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.primary.opacity(0.30), Theme.accent.opacity(0.26)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 94, height: 94)
                    Image(systemName: "cross.case.circle.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Mehr Klarheit in Sekunden")
                        .font(.system(size: 29, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Foto hochladen oder direkt aufnehmen – mit ruhiger, vorsichtiger Ersteinschätzung auf Deutsch.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.76))
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    HeroPill(icon: "camera", text: "Fotoanalyse")
                    HeroPill(icon: "message.fill", text: "Chat")
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        MiniBadge(text: "Sichtbare Hinweise")
                        MiniBadge(text: "Nächste Schritte")
                    }
                    Text("Eine schnelle Einordnung kann dir helfen, ruhiger zu entscheiden, was als Nächstes sinnvoll ist.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.84))
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
            }
        }
        .glassCard(padding: 20, cornerRadius: 28)
    }
}

private struct MiniBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Theme.primary.opacity(0.14)))
    }
}

private struct AgeRingCard: View {
    let age: Int
    let decrement: () -> Void
    let increment: () -> Void

    private var progress: CGFloat {
        CGFloat(age - 18) / 72
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Wie alt bist du?")
                .font(.headline)
                .foregroundStyle(.white)

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 16)
                    .frame(width: 196, height: 196)

                Circle()
                    .trim(from: 0, to: max(0.04, min(progress, 1)))
                    .stroke(
                        LinearGradient(colors: [Theme.primary, Theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 196, height: 196)
                    .animation(.spring(response: 0.34, dampingFraction: 0.84), value: age)

                VStack(spacing: 4) {
                    Text("\(age)")
                        .font(.system(size: 54, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Jahre")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.64))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)

            HStack(spacing: 12) {
                controlButton(systemName: "minus", action: decrement)
                controlButton(systemName: "plus", action: increment)
            }
        }
        .glassCard(padding: 20, cornerRadius: 28)
    }

    private func controlButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.10), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

private struct FlexibleConditionCloud: View {
    let selected: [HealthCondition]
    let toggle: (HealthCondition) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 10)], spacing: 10) {
            ForEach(HealthCondition.allCases) { condition in
                SelectableChip(title: condition.rawValue, selected: selected.contains(condition)) {
                    toggle(condition)
                }
            }
        }
    }
}

private struct InputTextArea: View {
    @Binding var text: String
    let placeholder: String

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))
                .frame(minHeight: 120)
            TextEditor(text: $text)
                .scrollContentBackground(.hidden)
                .foregroundStyle(.white)
                .padding(10)
                .frame(minHeight: 120)
                .background(Color.clear)
            if text.trimmed.isEmpty {
                Text(placeholder)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.40))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 18)
                    .allowsHitTesting(false)
            }
        }
    }
}
