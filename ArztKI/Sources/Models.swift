import Foundation

struct UserProfile: Codable, Equatable {
    var age: Int = 32
    var sexAtBirth: SexAtBirth = .weiblich
    var pregnancyStatus: PregnancyStatus = .nichtRelevant
    var focusAreas: [FocusArea] = [.haut, .gesicht]
    var conditions: [HealthCondition] = []
    var medications: String = ""
    var allergies: String = ""
    var mainGoal: MainGoal = .schnelleEinschaetzung
    var responseStyle: ResponseStyle = .ausgewogen

    static let defaultAdult = UserProfile()

    var summaryRows: [ProfileRow] {
        [
            ProfileRow(title: "Alter", value: "\(age) Jahre"),
            ProfileRow(title: "Geburtsgeschlecht", value: sexAtBirth.rawValue),
            ProfileRow(title: "Fokus", value: focusAreas.isEmpty ? "Keine Auswahl" : focusAreas.map(\.rawValue).joined(separator: ", ")),
            ProfileRow(title: "Vorerkrankungen", value: conditions.isEmpty ? "Keine Angaben" : conditions.map(\.rawValue).joined(separator: ", ")),
            ProfileRow(title: "Regelmäßige Medikamente", value: medications.trimmedOrPlaceholder("Keine Angaben")),
            ProfileRow(title: "Allergien", value: allergies.trimmedOrPlaceholder("Keine Angaben")),
            ProfileRow(title: "Hauptziel", value: mainGoal.rawValue),
            ProfileRow(title: "Antwortstil", value: responseStyle.rawValue)
        ]
    }

    var promptContext: String {
        let focus = focusAreas.isEmpty ? "Keine Auswahl" : focusAreas.map(\.rawValue).joined(separator: ", ")
        let conditions = conditions.isEmpty ? "Keine Angaben" : conditions.map(\.rawValue).joined(separator: ", ")
        let meds = medications.trimmedOrPlaceholder("Keine Angaben")
        let allergies = allergies.trimmedOrPlaceholder("Keine Angaben")

        return """
        Nutzerprofil:
        - Alter: \(age)
        - Geburtsgeschlecht: \(sexAtBirth.promptValue)
        - Schwangerschaft möglich / relevant: \(pregnancyStatus.promptValue(for: sexAtBirth))
        - Fokusbereiche: \(focus)
        - Vorerkrankungen / relevante Themen: \(conditions)
        - Regelmäßige Medikamente: \(meds)
        - Allergien: \(allergies)
        - Hauptziel: \(mainGoal.rawValue)
        - Gewünschter Stil: \(responseStyle.rawValue)
        """
    }
}

struct ProfileRow: Hashable {
    let title: String
    let value: String
}

enum SexAtBirth: String, CaseIterable, Codable, Identifiable {
    case weiblich = "Weiblich"
    case maennlich = "Männlich"
    case divers = "Divers"
    case keineAngabe = "Keine Angabe"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .weiblich: return "figure.stand.dress.line.vertical.figure"
        case .maennlich: return "figure.stand"
        case .divers: return "person.2.wave.2"
        case .keineAngabe: return "questionmark.circle"
        }
    }

    var promptValue: String {
        switch self {
        case .weiblich: return "weiblich"
        case .maennlich: return "männlich"
        case .divers: return "divers"
        case .keineAngabe: return "keine Angabe"
        }
    }
}

enum PregnancyStatus: String, CaseIterable, Codable, Identifiable {
    case ja = "Ja"
    case nein = "Nein"
    case lieberNichtSagen = "Lieber nicht sagen"
    case nichtRelevant = "Nicht relevant"

    var id: String { rawValue }

    func promptValue(for sex: SexAtBirth) -> String {
        guard sex == .weiblich else { return "nicht relevant" }
        switch self {
        case .ja: return "ja"
        case .nein: return "nein"
        case .lieberNichtSagen: return "lieber nicht sagen"
        case .nichtRelevant: return "nicht relevant"
        }
    }
}

enum FocusArea: String, CaseIterable, Codable, Identifiable {
    case haut = "Haut"
    case gesicht = "Gesicht"
    case auge = "Auge"
    case mund = "Mund"
    case haare = "Haar & Kopfhaut"
    case haende = "Hände"
    case fuesse = "Füße"
    case muttermale = "Muttermale"
    case wunden = "Wunden"
    case intim = "Intimbereich"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .haut: return "sparkles.rectangle.stack"
        case .gesicht: return "face.smiling"
        case .auge: return "eye"
        case .mund: return "mouth"
        case .haare: return "scissors"
        case .haende: return "hand.raised"
        case .fuesse: return "figure.walk"
        case .muttermale: return "circle.grid.2x2"
        case .wunden: return "cross.case"
        case .intim: return "shield.lefthalf.filled"
        }
    }
}

enum HealthCondition: String, CaseIterable, Codable, Identifiable {
    case allergien = "Allergien"
    case asthma = "Asthma"
    case neurodermitis = "Neurodermitis"
    case akne = "Akne"
    case diabetes = "Diabetes"
    case psoriasis = "Psoriasis"
    case immunschwach = "Geschwächtes Immunsystem"
    case herzKreislauf = "Herz / Kreislauf"
    case schilddruese = "Schilddrüse"

    var id: String { rawValue }
}

enum MainGoal: String, CaseIterable, Codable, Identifiable {
    case schnelleEinschaetzung = "Schnelle Ersteinschätzung"
    case fotoEinordnen = "Foto besser einordnen"
    case arztterminVorbereiten = "Vor Arzttermin vorbereitet sein"
    case beruhigung = "Mehr Klarheit & weniger Grübeln"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .schnelleEinschaetzung: return "bolt.heart"
        case .fotoEinordnen: return "camera.viewfinder"
        case .arztterminVorbereiten: return "doc.text.magnifyingglass"
        case .beruhigung: return "brain.head.profile"
        }
    }

    var subtitle: String {
        switch self {
        case .schnelleEinschaetzung:
            return "Klare nächste Schritte in wenigen Sekunden."
        case .fotoEinordnen:
            return "Sichtbare Merkmale strukturiert aufbereitet."
        case .arztterminVorbereiten:
            return "Wichtige Fragen und Beobachtungen sortiert."
        case .beruhigung:
            return "Ruhe schaffen, ohne falsche Sicherheit zu geben."
        }
    }
}

enum ResponseStyle: String, CaseIterable, Codable, Identifiable {
    case kurzKlar = "Kurz & klar"
    case ausgewogen = "Ausgewogen"
    case beruhigend = "Beruhigend"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .kurzKlar: return "Direkt, knapp, auf den Punkt."
        case .ausgewogen: return "Klar strukturiert mit kurzer Einordnung."
        case .beruhigend: return "Ruhig, empathisch und verständlich erklärt."
        }
    }
}

struct PaywallPlan: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let priceText: String
    let badge: String?
    let footnote: String
}

enum PaywallContext: String, Codable {
    case afterFirstResult
    case afterFollowUpAttempt
    case afterSecondPhotoAttempt
    case profileUpgrade

    var icon: String {
        switch self {
        case .afterFirstResult:
            return "sparkles"
        case .afterFollowUpAttempt:
            return "bubble.left.and.bubble.right"
        case .afterSecondPhotoAttempt:
            return "camera.viewfinder"
        case .profileUpgrade:
            return "person.crop.circle"
        }
    }
}

enum PaywallPresentationStyle: String, Codable {
    case sheet
    case fullScreen
}

struct ActivePaywall: Identifiable, Equatable {
    let id = UUID()
    let context: PaywallContext
    let style: PaywallPresentationStyle
}

enum MessageRole: String, Equatable {
    case user
    case assistant
}

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let role: MessageRole
    let text: String
    let richResponse: ChatAIResponse?
    let imageData: Data?

    static func user(text: String, imageData: Data?) -> ChatMessage {
        ChatMessage(role: .user, text: text, richResponse: nil, imageData: imageData)
    }

    static func assistant(_ response: ChatAIResponse) -> ChatMessage {
        ChatMessage(role: .assistant, text: response.answerText, richResponse: response, imageData: nil)
    }

    static func assistantText(_ text: String) -> ChatMessage {
        ChatMessage(
            role: .assistant,
            text: text,
            richResponse: ChatAIResponse(
                kind: "chat_response",
                renderMode: .text,
                headline: "Hinweis",
                answerText: text,
                followUpQuestions: [],
                quickActions: [],
                cards: [],
                shouldSuggestPhoto: false,
                disclaimer: "Arzt KI ersetzt keine Diagnose oder Notfallhilfe."
            ),
            imageData: nil
        )
    }
}

enum ChatRenderMode: String, Codable {
    case text
    case richUI = "rich_ui"
}

struct QuickAction: Codable, Equatable, Hashable {
    let id: String
    let title: String
}

enum InsightSeverity: String, Codable {
    case neutral
    case info
    case warning
    case urgent
}

struct InsightCard: Codable, Equatable, Hashable {
    let type: String
    let title: String
    let body: String
    let bullets: [String]
    let severity: InsightSeverity
}

struct ChatAIResponse: Codable, Equatable {
    let kind: String
    let renderMode: ChatRenderMode
    let headline: String
    let answerText: String
    let followUpQuestions: [String]
    let quickActions: [QuickAction]
    let cards: [InsightCard]
    let shouldSuggestPhoto: Bool
    let disclaimer: String

    static func welcome(for profile: UserProfile) -> ChatAIResponse {
        let focus = profile.focusAreas.isEmpty ? "deinem Anliegen" : profile.focusAreas.prefix(2).map { $0.rawValue.lowercased() }.joined(separator: " & ")

        return ChatAIResponse(
            kind: "chat_response",
            renderMode: .richUI,
            headline: "Willkommen bei Arzt KI",
            answerText: "Beschreibe kurz, was dir Sorgen macht – oder lade direkt ein Foto hoch. Ich helfe dir mit einer vorsichtigen Ersteinschätzung und klaren nächsten Schritten rund um \(focus).",
            followUpQuestions: [
                "Seit wann besteht das Problem?",
                "Hat es sich verändert oder ausgebreitet?",
                "Gibt es Schmerzen, Fieber, Juckreiz oder Schwellung?"
            ],
            quickActions: [
                QuickAction(id: "kamera_oeffnen", title: "Foto aufnehmen"),
                QuickAction(id: "mehr_details", title: "Mehr Details"),
                QuickAction(id: "arzttermin_vorbereiten", title: "Arzttermin vorbereiten")
            ],
            cards: [
                InsightCard(
                    type: "overview",
                    title: "So unterstützt dich Arzt KI",
                    body: "Schnelle Orientierung bei Beschwerden, Bildern und typischen Rückfragen – ruhig formuliert und auf Deutsch.",
                    bullets: [
                        "Text und Foto kombinieren",
                        "Mögliche Warnzeichen hervorheben",
                        "Sinnvolle nächste Schritte nennen"
                    ],
                    severity: .info
                ),
                InsightCard(
                    type: "warning",
                    title: "Wichtig",
                    body: "Arzt KI ersetzt keine ärztliche Untersuchung und keine Notfallhilfe.",
                    bullets: [
                        "Bei lebensbedrohlichen Symptomen sofort 112",
                        "Bei dringenden, aber nicht lebensbedrohlichen Beschwerden kann 116117 passend sein"
                    ],
                    severity: .warning
                )
            ],
            shouldSuggestPhoto: true,
            disclaimer: "KI-basierte Ersteinschätzung, keine Diagnose."
        )
    }
}

enum RiskLevel: String, Codable {
    case niedrig = "niedrig"
    case mittel = "mittel"
    case hoch = "hoch"
    case dringend = "dringend"
}

struct VisibleFinding: Codable, Equatable, Hashable {
    let title: String
    let detail: String
}

struct PossibleExplanation: Codable, Equatable, Hashable {
    let name: String
    let why: String
    let likelihood: String
}

struct ImageAssessmentResponse: Codable, Equatable {
    let kind: String
    let headline: String
    let summary: String
    let confidenceScore: Int
    let confidenceLabel: String
    let visibleFindings: [VisibleFinding]
    let possibleExplanations: [PossibleExplanation]
    let riskLevel: RiskLevel
    let recommendedTimeframe: String
    let nextSteps: [String]
    let redFlags: [String]
    let questionsToAsk: [String]
    let needsBetterPhoto: Bool
    let disclaimer: String
}
