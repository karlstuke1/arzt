import SwiftUI
import UIKit
import AVFoundation

enum AppConfig {
    static let endpoint = URL(string: "https://openrouter.ai/api/v1/chat/completions")!
    static let apiKey = Bundle.main.infoString(for: "OPENROUTER_API_KEY") ?? ""
    static let appName = Bundle.main.infoString(for: "OPENROUTER_APP_NAME") ?? "Arzt KI"
    static let siteURL = Bundle.main.infoString(for: "OPENROUTER_SITE_URL") ?? ""
    static let chatModel = Bundle.main.infoString(for: "OPENROUTER_CHAT_MODEL") ?? "google/gemini-3-flash-preview"
    static let visionModel = Bundle.main.infoString(for: "OPENROUTER_VISION_MODEL") ?? "google/gemini-3-flash-preview"
    static let yearlyProductID = Bundle.main.infoString(for: "YEARLY_PRODUCT_ID") ?? "arztki.premium.yearly"
    static let monthlyProductID = Bundle.main.infoString(for: "MONTHLY_PRODUCT_ID") ?? "arztki.premium.monthly"
    static let productIDs = [yearlyProductID, monthlyProductID]
    static let enableSounds = Bundle.main.infoBool(for: "ENABLE_UI_SOUNDS") ?? true
}

enum Theme {
    static let primary = Color(hex: 0x60D7FF)
    static let primaryDeep = Color(hex: 0x2C7FFF)
    static let accent = Color(hex: 0x7C5CFF)
    static let success = Color(hex: 0x3CD48E)
    static let warning = Color(hex: 0xF7B84B)
    static let urgent = Color(hex: 0xFF6B78)
    static let bgTop = Color(hex: 0x071224)
    static let bgBottom = Color(hex: 0x10233E)
    static let card = Color.white.opacity(0.08)
    static let cardStrong = Color.white.opacity(0.12)
}

extension Bundle {
    func infoString(for key: String) -> String? {
        object(forInfoDictionaryKey: key) as? String
    }

    func infoBool(for key: String) -> Bool? {
        object(forInfoDictionaryKey: key) as? Bool
    }
}

extension Color {
    init(hex: Int, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

struct AppBackground: View {
    var style: BackgroundStyle = .content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.bgTop, Theme.bgBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Theme.primary.opacity(style.primaryOpacity))
                .frame(width: 260, height: 260)
                .blur(radius: style.primaryBlur)
                .offset(x: style.primaryOffset.width, y: style.primaryOffset.height)

            Circle()
                .fill(Theme.accent.opacity(style.accentOpacity))
                .frame(width: 240, height: 240)
                .blur(radius: style.accentBlur)
                .offset(x: style.accentOffset.width, y: style.accentOffset.height)

            Circle()
                .fill(Color.white.opacity(style.tertiaryOpacity))
                .frame(width: 180, height: 180)
                .blur(radius: 36)
                .offset(x: style.tertiaryOffset.width, y: style.tertiaryOffset.height)
        }
    }
}

enum BackgroundStyle {
    case onboarding
    case content
    case paywall

    var primaryOpacity: Double {
        switch self {
        case .onboarding: return 0.18
        case .content: return 0.14
        case .paywall: return 0.20
        }
    }

    var accentOpacity: Double {
        switch self {
        case .onboarding: return 0.18
        case .content: return 0.13
        case .paywall: return 0.16
        }
    }

    var tertiaryOpacity: Double {
        switch self {
        case .onboarding: return 0.08
        case .content: return 0.05
        case .paywall: return 0.06
        }
    }

    var primaryBlur: CGFloat {
        switch self {
        case .onboarding: return 60
        case .content: return 70
        case .paywall: return 56
        }
    }

    var accentBlur: CGFloat {
        switch self {
        case .onboarding: return 50
        case .content: return 60
        case .paywall: return 52
        }
    }

    var primaryOffset: CGSize {
        switch self {
        case .onboarding: return CGSize(width: -140, height: -240)
        case .content: return CGSize(width: -120, height: -220)
        case .paywall: return CGSize(width: -110, height: -210)
        }
    }

    var accentOffset: CGSize {
        switch self {
        case .onboarding: return CGSize(width: 150, height: 220)
        case .content: return CGSize(width: 130, height: 240)
        case .paywall: return CGSize(width: 135, height: 200)
        }
    }

    var tertiaryOffset: CGSize {
        switch self {
        case .onboarding: return CGSize(width: 90, height: -30)
        case .content: return CGSize(width: 0, height: 280)
        case .paywall: return CGSize(width: 70, height: 260)
        }
    }
}

struct OnboardingAmbientLayer: View {
    let step: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animate = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.primary.opacity(reduceMotion ? 0.10 : 0.14))
                .frame(width: 260, height: 260)
                .blur(radius: 40)
                .offset(
                    x: reduceMotion ? -110 : (animate ? -150 : -90),
                    y: reduceMotion ? -220 : (animate ? -250 : -190)
                )

            RoundedRectangle(cornerRadius: 90, style: .continuous)
                .fill(Theme.accent.opacity(reduceMotion ? 0.08 : 0.12))
                .frame(width: 260, height: 240)
                .rotationEffect(.degrees(reduceMotion ? -8 : (animate ? 18 : -14)))
                .blur(radius: 52)
                .offset(
                    x: reduceMotion ? 150 : (animate ? 140 : 180),
                    y: reduceMotion ? -10 : (animate ? -40 : 30)
                )

            Circle()
                .fill(Color.white.opacity(reduceMotion ? 0.04 : 0.06))
                .frame(width: 180, height: 180)
                .blur(radius: 34)
                .offset(
                    x: reduceMotion ? 48 : (animate ? 110 : 20),
                    y: reduceMotion ? 235 : (animate ? 260 : 210)
                )
        }
        .animation(reduceMotion ? .easeOut(duration: 0.24) : .spring(response: 0.85, dampingFraction: 0.84), value: step)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
        .allowsHitTesting(false)
    }
}

struct GlassCardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            )
    }
}

struct PressScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.992 : 1))
            .opacity(configuration.isPressed ? 0.97 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.20, dampingFraction: 0.88), value: configuration.isPressed)
    }
}

struct LiftInModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    func body(content: Content) -> some View {
        content
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared || reduceMotion ? 0 : 18)
            .scaleEffect(hasAppeared || reduceMotion ? 1 : 0.985)
            .onAppear {
                if reduceMotion {
                    hasAppeared = true
                } else {
                    withAnimation(.spring(response: 0.46, dampingFraction: 0.86)) {
                        hasAppeared = true
                    }
                }
            }
    }
}

extension View {
    func glassCard(padding: CGFloat = 16, cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassCardModifier(padding: padding, cornerRadius: cornerRadius))
    }

    func liftIn() -> some View {
        modifier(LiftInModifier())
    }
}

extension Array where Element: Equatable {
    mutating func togglePresence(_ element: Element) {
        if let index = firstIndex(of: element) {
            remove(at: index)
        } else {
            append(element)
        }
    }
}

extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedOrNil: String? {
        let value = trimmed
        return value.isEmpty ? nil : value
    }

    func trimmedOrPlaceholder(_ placeholder: String) -> String {
        trimmedOrNil ?? placeholder
    }
}

extension UIImage {
    func resizedForUpload(maxDimension: CGFloat = 1440, compression: CGFloat = 0.82) -> Data? {
        let largestSide = max(size.width, size.height)
        let scale = min(1, maxDimension / largestSide)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let image = renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
        return image.jpegData(compressionQuality: compression)
    }

    func base64DataURL(maxDimension: CGFloat = 1440, compression: CGFloat = 0.82) -> String? {
        guard let data = resizedForUpload(maxDimension: maxDimension, compression: compression) else { return nil }
        return "data:image/jpeg;base64,\(data.base64EncodedString())"
    }
}

enum AppSound: String {
    case tap = "SFXTap"
    case next = "SFXNext"
    case success = "SFXSuccess"
    case capture = "SFXCapture"

    var volume: Float {
        switch self {
        case .tap: return 0.26
        case .next: return 0.30
        case .success: return 0.34
        case .capture: return 0.38
        }
    }
}

final class SoundManager {
    static let shared = SoundManager()

    private var activePlayers: [String: AVAudioPlayer] = [:]

    private init() {
        guard AppConfig.enableSounds else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func play(_ sound: AppSound) {
        guard AppConfig.enableSounds else { return }
        guard let asset = NSDataAsset(name: sound.rawValue) else { return }

        do {
            let player = try AVAudioPlayer(data: asset.data)
            player.volume = sound.volume
            player.prepareToPlay()
            activePlayers[sound.rawValue] = player
            player.play()
        } catch {
            // Intentionally silent fallback if bundled sound cannot be played.
        }
    }
}

enum Haptics {
    static func selection() {
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium, intensity: CGFloat = 1) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: intensity)
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
}

enum Experience {
    static func tap() {
        Haptics.selection()
        SoundManager.shared.play(.tap)
    }

    static func advance() {
        Haptics.impact(.soft, intensity: 0.95)
        SoundManager.shared.play(.next)
    }

    static func success() {
        Haptics.notification(.success)
        SoundManager.shared.play(.success)
    }

    static func warning() {
        Haptics.notification(.warning)
    }

    static func capture() {
        Haptics.impact(.rigid, intensity: 0.9)
        SoundManager.shared.play(.capture)
    }
}

enum JSONExtractor {
    static func firstJSONObject(in text: String) -> String? {
        var depth = 0
        var startIndex: String.Index?
        var isInsideString = false
        var isEscaped = false

        for index in text.indices {
            let char = text[index]

            if isInsideString {
                if isEscaped {
                    isEscaped = false
                } else if char == "\\" {
                    isEscaped = true
                } else if char == "\"" {
                    isInsideString = false
                }
                continue
            }

            if char == "\"" {
                isInsideString = true
                continue
            }

            if char == "{" {
                if depth == 0 {
                    startIndex = index
                }
                depth += 1
            } else if char == "}" {
                depth -= 1
                if depth == 0, let start = startIndex {
                    return String(text[start...index])
                }
            }
        }

        return nil
    }
}
