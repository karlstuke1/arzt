import SwiftUI
import PhotosUI
import UIKit

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var draftText: String = ""
    @Published var attachedImage: UIImage?
    @Published var isSending = false
    @Published var inlineError: String?

    func bootstrap(profile: UserProfile) {
        guard messages.isEmpty else { return }
        messages = [.assistant(ChatAIResponse.welcome(for: profile))]
    }

    func send(profile: UserProfile) async -> Bool {
        let text = draftText.trimmed
        guard !text.isEmpty || attachedImage != nil else { return false }

        let history = messages
        let previewImageData = attachedImage?.resizedForUpload(maxDimension: 900, compression: 0.72)
        let userText = text.isEmpty ? "Bitte bewerte dieses Foto vorsichtig." : text
        let uploadImage = attachedImage

        messages.append(.user(text: userText, imageData: previewImageData))
        draftText = ""
        attachedImage = nil
        inlineError = nil
        isSending = true
        defer { isSending = false }

        do {
            let response = try await AIService.shared.sendChat(history: history, newText: userText, image: uploadImage, profile: profile)
            messages.append(.assistant(response))
            Experience.success()
            return true
        } catch {
            let fallback = "Die Anfrage konnte gerade nicht verarbeitet werden. Bitte versuche es erneut."
            inlineError = error.localizedDescription
            messages.append(.assistantText(fallback))
            Experience.warning()
            return false
        }
    }
}

struct HomeTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            ChatScreenView(onOpenCamera: {
                selectedTab = 1
            })
            .tag(0)
            .tabItem {
                Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
            }

            CameraScreenView()
                .tag(1)
                .tabItem {
                    Label("Kamera", systemImage: "camera.fill")
                }

            ProfileScreenView()
                .tag(2)
                .tabItem {
                    Label("Profil", systemImage: "person.crop.circle.fill")
                }
        }
        .tint(Theme.primary)
    }
}

struct ChatScreenView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @StateObject private var vm = ChatViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @FocusState private var textFieldFocused: Bool

    let onOpenCamera: () -> Void

    var body: some View {
        ZStack {
            AppBackground(style: .content)

            VStack(spacing: 0) {
                header

                Divider()
                    .overlay(Color.white.opacity(0.08))

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 14) {
                            if let inlineError = vm.inlineError {
                                Text(inlineError)
                                    .font(.footnote)
                                    .foregroundStyle(Theme.warning)
                                    .padding(.top, 6)
                            }

                            ForEach(vm.messages) { message in
                                ChatBubbleView(message: message) { action in
                                    handleQuickAction(action)
                                }
                                .id(message.id)
                            }

                            if vm.isSending {
                                HStack(spacing: 12) {
                                    ProgressView()
                                        .tint(Theme.primary)
                                    Text("Arzt KI denkt nach …")
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.72))
                                    Spacer()
                                }
                                .padding(16)
                                .glassCard(padding: 16, cornerRadius: 20)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 18)
                        .padding(.bottom, 12)
                    }
                    .onChange(of: vm.messages.count) { _, _ in
                        if let last = vm.messages.last?.id {
                            withAnimation(.easeOut(duration: 0.22)) {
                                proxy.scrollTo(last, anchor: .bottom)
                            }
                        }
                    }
                }

                composer
            }
        }
        .task {
            vm.bootstrap(profile: appState.profile)
        }
        .onChange(of: selectedPhotoItem) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await MainActor.run {
                        vm.attachedImage = image
                        Experience.tap()
                    }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Arzt KI Chat")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Fragen stellen, Fotos ergänzen und schnell einordnen lassen")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                }
                Spacer()
                Button {
                    Experience.tap()
                    onOpenCamera()
                } label: {
                    Image(systemName: "camera.fill")
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Circle().fill(Theme.primary.opacity(0.18)))
                }
                .buttonStyle(PressScaleButtonStyle())
            }

            HStack(spacing: 10) {
                HeroPill(icon: "checkmark.shield", text: "Vorsichtige Einschätzung")
                HeroPill(icon: "photo", text: "Foto optional")
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 14)
    }

    private var composer: some View {
        VStack(spacing: 12) {
            if let image = vm.attachedImage {
                HStack(alignment: .top, spacing: 12) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 84, height: 84)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Foto angehängt")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Du kannst eine Frage ergänzen oder direkt senden.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    Spacer()
                    Button {
                        Experience.tap()
                        vm.attachedImage = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white.opacity(0.78))
                    }
                    .buttonStyle(PressScaleButtonStyle())
                }
                .glassCard(padding: 14, cornerRadius: 22)
            }

            HStack(alignment: .bottom, spacing: 12) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                    TextEditor(text: $vm.draftText)
                        .scrollContentBackground(.hidden)
                        .focused($textFieldFocused)
                        .frame(minHeight: 54, maxHeight: 110)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .foregroundStyle(.white)
                        .background(Color.clear)
                    if vm.draftText.trimmed.isEmpty {
                        Text("Beschreibe dein Anliegen oder ergänze dein Foto …")
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.40))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }

                Button {
                    submitMessage()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(LinearGradient(colors: [Theme.primary, Theme.primaryDeep], startPoint: .topLeading, endPoint: .bottomTrailing)))
                }
                .buttonStyle(PressScaleButtonStyle())
                .disabled(vm.isSending)
                .opacity(vm.isSending ? 0.5 : 1)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial)
    }

    private func handleQuickAction(_ action: QuickAction) {
        switch action.id {
        case "kamera_oeffnen":
            onOpenCamera()
        case "mehr_details":
            vm.draftText = "Mehr Details: "
            textFieldFocused = true
        case "arzttermin_vorbereiten":
            vm.draftText = "Welche Punkte sollte ich für meinen Arzttermin notieren?"
            textFieldFocused = true
        default:
            vm.draftText = action.title + ": "
            textFieldFocused = true
        }
    }

    private func submitMessage() {
        Experience.tap()
        textFieldFocused = false

        guard appState.requestPremiumAccessIfNeeded(
            for: .afterFollowUpAttempt,
            hasPremiumAccess: subscriptionManager.hasAccess
        ) else {
            return
        }

        Task {
            let didSucceed = await vm.send(profile: appState.profile)
            if didSucceed {
                appState.noteSuccessfulCoreExperience()
            }
        }
    }
}

struct CameraScreenView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @StateObject private var camera = CameraManager()
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var note: String = ""
    @State private var analysisResult: ImageAssessmentResponse?
    @State private var isAnalyzing = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            AppBackground(style: .content)

            Group {
                if let image = camera.capturedImage {
                    capturedImageFlow(image)
                } else if camera.permissionDenied {
                    permissionView
                } else {
                    liveCameraView
                }
            }
        }
        .onAppear {
            camera.start()
        }
        .onDisappear {
            camera.stop()
        }
        .onChange(of: selectedPhotoItem) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await MainActor.run {
                        camera.capturedImage = image
                        analysisResult = nil
                        errorMessage = nil
                        Experience.tap()
                    }
                }
            }
        }
    }

    private var liveCameraView: some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Direkte Fotoanalyse")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text("Foto aufnehmen und direkt vorsichtig einordnen lassen")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.top, 16)

            CameraPreviewView(session: camera.session)
                .overlay(alignment: .center) {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color.white.opacity(0.22), style: StrokeStyle(lineWidth: 1.3, dash: [8, 8]))
                        .padding(24)
                }
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
                .padding(.horizontal, 18)
                .padding(.top, 4)

            HStack(spacing: 16) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Galerie", systemImage: "photo")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                        )
                }

                Button {
                    camera.capturePhoto()
                } label: {
                    ZStack {
                        Circle()
                            .fill(.white)
                            .frame(width: 74, height: 74)
                        Circle()
                            .stroke(Color.white.opacity(0.44), lineWidth: 5)
                            .frame(width: 92, height: 92)
                    }
                }
                .buttonStyle(PressScaleButtonStyle())

                Button {
                    Experience.tap()
                    camera.switchCamera()
                } label: {
                    Label("Wechseln", systemImage: "arrow.triangle.2.circlepath.camera")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.08))
                        )
                }
                .buttonStyle(PressScaleButtonStyle())
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
    }

    private func capturedImageFlow(_ image: UIImage) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Foto bereit")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Text("Optional: Ergänze kurz, worum es geht. Dann startet die Analyse.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    Spacer()
                    Button {
                        Experience.tap()
                        camera.retakes()
                        note = ""
                        analysisResult = nil
                        errorMessage = nil
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(Circle().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(PressScaleButtonStyle())
                }
                .padding(.top, 16)

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Color.white.opacity(0.10), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 12) {
                    Text("Was macht dir Sorgen?")
                        .font(.headline)
                        .foregroundStyle(.white)
                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .frame(minHeight: 120)
                        TextEditor(text: $note)
                            .scrollContentBackground(.hidden)
                            .foregroundStyle(.white)
                            .frame(minHeight: 120)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.clear)
                        if note.trimmed.isEmpty {
                            Text("z. B. Juckt seit gestern, wurde größer, ist warm, brennt …")
                                .font(.body)
                                .foregroundStyle(.white.opacity(0.40))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                    }
                }
                .glassCard(padding: 16)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Theme.warning)
                }

                PrimaryCTAButton(title: "Foto jetzt analysieren", icon: "sparkles", isLoading: isAnalyzing) {
                    beginAnalysis(for: image)
                }
                .disabled(isAnalyzing)
                .opacity(isAnalyzing ? 0.55 : 1)

                if let analysisResult {
                    ImageAssessmentView(result: analysisResult)
                        .padding(.top, 4)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 18)
        }
        .animation(.spring(response: 0.46, dampingFraction: 0.88), value: analysisResult != nil)
    }

    private var permissionView: some View {
        VStack(spacing: 16) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Theme.primary.opacity(0.16))
                    .frame(width: 92, height: 92)
                Image(systemName: "camera.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Theme.primary)
            }
            Text("Kamerazugriff benötigt")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("Bitte erlaube in den iPhone-Einstellungen den Kamerazugriff, damit du Fotos direkt in Arzt KI aufnehmen kannst.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.74))
                .padding(.horizontal, 28)
            PrimaryCTAButton(title: "Einstellungen öffnen", icon: "gearshape.fill") {
                Experience.tap()
                camera.openSettings()
            }
            .padding(.horizontal, 28)
            Spacer()
        }
    }

    private func beginAnalysis(for image: UIImage) {
        Experience.tap()

        guard appState.requestPremiumAccessIfNeeded(
            for: .afterSecondPhotoAttempt,
            hasPremiumAccess: subscriptionManager.hasAccess
        ) else {
            return
        }

        Task {
            let didSucceed = await analyze(image)
            if didSucceed {
                appState.noteSuccessfulCoreExperience()
            }
        }
    }

    private func analyze(_ image: UIImage) async -> Bool {
        errorMessage = nil
        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            analysisResult = try await AIService.shared.analyzeImage(image, note: note, profile: appState.profile)
            Experience.success()
            return true
        } catch {
            errorMessage = error.localizedDescription
            Experience.warning()
            return false
        }
    }
}

struct ProfileScreenView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var subscriptionManager: SubscriptionManager

    var body: some View {
        ZStack {
            AppBackground(style: .content)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Dein Profil")
                            .font(.system(size: 30, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Alles, was du im Onboarding gewählt hast – plus schnelle Account-Aktionen.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.top, 16)

                    InfoSurface(title: "Status") {
                        HStack(spacing: 10) {
                            HeroPill(
                                icon: subscriptionManager.hasAccess ? "checkmark.seal.fill" : "lock.fill",
                                text: subscriptionManager.accessBadgeText
                            )
                            HeroPill(icon: "brain.head.profile", text: appState.profile.mainGoal.rawValue)
                        }
                    }

                    InfoSurface(title: "Gespeicherter Kontext") {
                        VStack(spacing: 12) {
                            ForEach(appState.profile.summaryRows, id: \.self) { row in
                                HStack(alignment: .top, spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(row.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white.opacity(0.68))
                                        Text(row.value)
                                            .font(.headline)
                                            .foregroundStyle(.white)
                                    }
                                    Spacer()
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(Color.white.opacity(0.05))
                                )
                            }
                        }
                    }

                    VStack(spacing: 12) {
                        if !subscriptionManager.hasAccess {
                            SecondaryCTAButton(title: "Alles freischalten", icon: "sparkles") {
                                appState.presentPaywall(for: .profileUpgrade)
                            }
                        }

                        SecondaryCTAButton(title: "Käufe wiederherstellen", icon: "arrow.clockwise") {
                            Task { await subscriptionManager.restorePurchases() }
                        }

                        #if DEBUG
                        if subscriptionManager.isTestModeEnabled {
                            SecondaryCTAButton(title: "Paywall wieder anzeigen", icon: "lock.fill") {
                                subscriptionManager.disableTestMode()
                            }
                        }
                        #endif

                        SecondaryCTAButton(title: "Onboarding neu ausfüllen", icon: "rectangle.and.pencil.and.ellipsis") {
                            Experience.tap()
                            appState.reset()
                        }
                    }

                    InfoSurface(title: "Sicherheit") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Arzt KI ist als vorsichtige Ersteinschätzung mit klaren Warnhinweisen gestaltet – nicht als definitive Diagnose-App.")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.82))
                            Text("Bei lebensbedrohlichen Symptomen sofort 112. Für dringende, aber nicht lebensbedrohliche Beschwerden in Deutschland kann 116117 passend sein.")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.82))
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
    }
}
