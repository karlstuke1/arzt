import SwiftUI

struct ProgressCapsules: View {
    let current: Int
    let total: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index <= current ? Theme.primary : Color.white.opacity(0.14))
                    .frame(width: index == current ? 30 : 18, height: index == current ? 10 : 8)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(index <= current ? 0.2 : 0.08), lineWidth: 1)
                    )
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: current)
    }
}

struct HeroPill: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(text)
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(.white.opacity(0.9))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.white.opacity(0.08)))
    }
}

struct FeatureBullet: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.primary.opacity(0.18))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .foregroundStyle(Theme.primary)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
        }
    }
}

struct SelectableTile: View {
    let title: String
    let subtitle: String?
    let icon: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle()
                            .fill(selected ? Theme.primary.opacity(0.22) : Color.white.opacity(0.08))
                            .frame(width: 42, height: 42)
                        Image(systemName: icon)
                            .foregroundStyle(selected ? Theme.primary : .white.opacity(0.85))
                    }
                    Spacer()
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(Theme.primary)
                    }
                }
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.72))
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(selected ? Theme.primary.opacity(0.12) : Theme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(selected ? Theme.primary.opacity(0.85) : Color.white.opacity(0.08), lineWidth: 1.3)
                    )
            )
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct SelectableChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.primary)
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(selected ? .white : .white.opacity(0.88))
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(selected ? Theme.primary.opacity(0.16) : Color.white.opacity(0.07))
                    .overlay(
                        Capsule()
                            .stroke(selected ? Theme.primary.opacity(0.85) : Color.white.opacity(0.10), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct PrimaryCTAButton: View {
    let title: String
    var icon: String? = nil
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if let icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .font(.headline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(colors: [Theme.primary, Theme.primaryDeep], startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: Theme.primary.opacity(0.32), radius: 14, x: 0, y: 10)
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct SecondaryCTAButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon {
                    Image(systemName: icon)
                }
                Text(title)
                    .font(.headline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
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

struct InfoSurface<Content: View>: View {
    var title: String? = nil
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            content
        }
        .glassCard()
    }
}

extension RiskLevel {
    var tint: Color {
        switch self {
        case .niedrig: return Theme.success
        case .mittel: return Theme.warning
        case .hoch: return Theme.urgent
        case .dringend: return Theme.urgent
        }
    }

    var icon: String {
        switch self {
        case .niedrig: return "checkmark.shield"
        case .mittel: return "exclamationmark.triangle"
        case .hoch: return "exclamationmark.octagon"
        case .dringend: return "cross.case.circle"
        }
    }

    var label: String {
        rawValue.capitalized
    }
}

extension InsightSeverity {
    var tint: Color {
        switch self {
        case .neutral: return Color.white.opacity(0.9)
        case .info: return Theme.primary
        case .warning: return Theme.warning
        case .urgent: return Theme.urgent
        }
    }

    var icon: String {
        switch self {
        case .neutral: return "circle.grid.2x2"
        case .info: return "info.circle"
        case .warning: return "exclamationmark.triangle"
        case .urgent: return "cross.case.circle"
        }
    }
}

struct RiskBadgeView: View {
    let level: RiskLevel

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: level.icon)
            Text("Dringlichkeit: \(level.label)")
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(level.tint)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(level.tint.opacity(0.14))
        )
    }
}

struct ConfidenceMeterView: View {
    let score: Int
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Sicherheit der visuellen Einschätzung")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(score)% · \(label)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.primary, Theme.accent], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * CGFloat(max(0, min(score, 100))) / 100)
                }
                .animation(.spring(response: 0.44, dampingFraction: 0.88), value: score)
            }
            .frame(height: 12)
        }
    }
}

struct ChatBubbleView: View {
    let message: ChatMessage
    var onQuickAction: ((QuickAction) -> Void)? = nil

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            if message.role == .assistant {
                avatar
            } else {
                Spacer(minLength: 30)
            }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 8) {
                if let imageData = message.imageData, let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 160, height: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.white.opacity(0.10), lineWidth: 1)
                        )
                }

                if message.role == .assistant, let response = message.richResponse {
                    RichAssistantResponseView(response: response, onQuickAction: onQuickAction)
                } else {
                    Text(message.text)
                        .font(.body)
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(message.role == .user ? Theme.primaryDeep.opacity(0.85) : Color.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                                )
                        )
                }
            }
            .frame(maxWidth: 340, alignment: message.role == .user ? .trailing : .leading)

            if message.role == .user {
                avatar
            } else {
                Spacer(minLength: 30)
            }
        }
        .transition(.opacity.combined(with: .move(edge: message.role == .assistant ? .leading : .trailing)))
    }

    private var avatar: some View {
        ZStack {
            Circle()
                .fill(message.role == .assistant ? Theme.primary.opacity(0.18) : Color.white.opacity(0.10))
                .frame(width: 34, height: 34)
            Image(systemName: message.role == .assistant ? "cross.case.fill" : "person.fill")
                .foregroundStyle(message.role == .assistant ? Theme.primary : .white.opacity(0.86))
        }
    }
}

struct RichAssistantResponseView: View {
    let response: ChatAIResponse
    var onQuickAction: ((QuickAction) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(response.headline)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(response.answerText)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.88))
            }

            if !response.cards.isEmpty {
                VStack(spacing: 10) {
                    ForEach(Array(response.cards.enumerated()), id: \.offset) { _, card in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: card.severity.icon)
                                    .foregroundStyle(card.severity.tint)
                                Text(card.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                            }
                            Text(card.body)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.82))
                            if !card.bullets.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    ForEach(Array(card.bullets.enumerated()), id: \.offset) { _, bullet in
                                        HStack(alignment: .top, spacing: 8) {
                                            Circle()
                                                .fill(card.severity.tint)
                                                .frame(width: 6, height: 6)
                                                .padding(.top, 6)
                                            Text(bullet)
                                                .font(.subheadline)
                                                .foregroundStyle(.white.opacity(0.86))
                                        }
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(card.severity.tint.opacity(0.35), lineWidth: 1)
                                )
                        )
                    }
                }
            }

            if !response.followUpQuestions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hilfreiche Rückfragen")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    ForEach(Array(response.followUpQuestions.enumerated()), id: \.offset) { index, question in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(index + 1).")
                                .foregroundStyle(Theme.primary)
                            Text(question)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.86))
                        }
                    }
                }
            }

            if !response.quickActions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Schnell starten")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    FlexibleButtonGrid(items: response.quickActions) { item in
                        onQuickAction?(item)
                    }
                }
            }

            Text(response.disclaimer)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.62))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.10), lineWidth: 1)
                )
        )
    }
}

struct FlexibleButtonGrid: View {
    let items: [QuickAction]
    let action: (QuickAction) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button {
                    Experience.tap()
                    action(item)
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Theme.primary.opacity(0.16))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Theme.primary.opacity(0.55), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
    }
}

struct ImageAssessmentView: View {
    let result: ImageAssessmentResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.headline)
                            .font(.title3.bold())
                            .foregroundStyle(.white)
                        Text(result.summary)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.86))
                    }
                    Spacer(minLength: 12)
                    RiskBadgeView(level: result.riskLevel)
                }

                ConfidenceMeterView(score: result.confidenceScore, label: result.confidenceLabel)
            }
            .glassCard()

            if !result.visibleFindings.isEmpty {
                InfoSurface(title: "Was auf dem Foto auffällt") {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(result.visibleFindings.enumerated()), id: \.offset) { _, item in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(item.detail)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.82))
                            }
                        }
                    }
                }
            }

            if !result.possibleExplanations.isEmpty {
                InfoSurface(title: "Mögliche Einordnung") {
                    VStack(spacing: 12) {
                        ForEach(Array(result.possibleExplanations.enumerated()), id: \.offset) { _, item in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.name)
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text(item.likelihood)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.primary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(Theme.primary.opacity(0.14)))
                                }
                                Text(item.why)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.82))
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color.white.opacity(0.05))
                            )
                        }
                    }
                }
            }

            if !result.nextSteps.isEmpty {
                InfoSurface(title: "Nächste Schritte") {
                    BulletList(items: result.nextSteps, tint: Theme.success)
                }
            }

            if !result.redFlags.isEmpty {
                InfoSurface(title: "Warnzeichen") {
                    BulletList(items: result.redFlags, tint: Theme.urgent)
                }
            }

            if !result.questionsToAsk.isEmpty {
                InfoSurface(title: "Was du zusätzlich beobachten kannst") {
                    BulletList(items: result.questionsToAsk, tint: Theme.primary)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Empfohlener Zeitrahmen")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(result.recommendedTimeframe)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
                if result.needsBetterPhoto {
                    Text("Für eine bessere Einschätzung hilft ein schärferes Foto bei gutem Licht.")
                        .font(.footnote)
                        .foregroundStyle(Theme.warning)
                }
                Text(result.disclaimer)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(.top, 4)
            }
            .glassCard()
        }
    }
}

struct BulletList: View {
    let items: [String]
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: 10) {
                    Circle()
                        .fill(tint)
                        .frame(width: 8, height: 8)
                        .padding(.top, 6)
                    Text(item)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }
}
