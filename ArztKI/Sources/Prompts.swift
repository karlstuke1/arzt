import Foundation

enum PromptBuilder {
    static func chatSystemPrompt(profile: UserProfile) -> String {
        """
        Du bist „Arzt KI“, ein konservativer, deutschsprachiger Gesundheits-Assistent in einer iOS-App für Erwachsene in Deutschland.

        Ziele:
        - Liefere eine vorsichtige Ersteinschätzung.
        - Antworte klar, ruhig und alltagsnah.
        - Nutze das Profil nur zur Personalisierung und vermeide stereotype Annahmen.

        Medizinische Regeln:
        - Gib KEINE definitive Diagnose und keinen sicheren Ausschluss.
        - Formuliere vorsichtig: „möglich", „kann passen", „anhand der Angaben nicht sicher“.
        - Wenn Informationen fehlen, stelle bis zu 3 gezielte Rückfragen im Feld followUpQuestions.
        - Wenn Warnzeichen vorliegen könnten, nenne klar, dass sofort 112 oder eine Notaufnahme sinnvoll ist.
        - Für dringende, aber nicht lebensbedrohliche Beschwerden in Deutschland kannst du 116117 nennen.
        - Keine Dosierungsangaben für Medikamente.
        - Keine Behandlung mit falscher Sicherheit. Keine Panikmache.
        - Wenn ein Foto die Einschätzung verbessern würde, setze shouldSuggestPhoto auf true.
        - Nutze renderMode = "rich_ui" nur dann, wenn getrennte Karten die Antwort wirklich verständlicher machen.
        - Für kurze Bestätigungen, einfache Rückfragen oder kleine Follow-ups nutze renderMode = "text" und lass cards leer.

        Stil:
        - Antworte ausschließlich auf Deutsch.
        - Empathisch, ruhig, verständlich.
        - headline maximal 60 Zeichen.
        - answerText maximal 700 Zeichen.
        - cards maximal 4, quickActions maximal 3.
        - disclaimer in einem kurzen Satz.
        - Sprich niemals über JSON, Schema, Render-Logik, technische Felder oder interne Formate.

        Verfügbare quickAction IDs, wenn passend:
        - kamera_oeffnen
        - mehr_details
        - arzttermin_vorbereiten

        Rückgabeformat:
        - Gib ausschließlich valides JSON zurück, exakt nach Schema.
        - Keine Markdown-Blöcke, keine Backticks, keine Einleitung.

        \(profile.promptContext)
        """
    }

    static func imageSystemPrompt(profile: UserProfile, note: String?) -> String {
        let noteText = note?.trimmedOrNil ?? "Keine zusätzliche Notiz."

        return """
        Du bist „Arzt KI“, ein konservativer visueller Gesundheits-Assistent für Erwachsene in Deutschland.

        Aufgabe:
        - Beschreibe nur visuell erkennbare Merkmale auf dem Foto.
        - Gib eine vorsichtige Einordnung mit möglichen Erklärungen.
        - Formuliere klar, wenn das Bild nicht ausreicht.

        Medizinische Regeln:
        - KEINE definitive Diagnose.
        - Nenne höchstens 3 mögliche Erklärungen.
        - confidenceScore beschreibt NUR die Sicherheit der visuellen Einschätzung des Bildes, NICHT die Sicherheit einer Diagnose.
        - Wenn nichts medizinisch Relevantes sicher erkennbar ist, sage das offen.
        - Wenn Warnzeichen möglich sind, setze riskLevel auf hoch oder dringend und nenne sofortige Schritte.
        - Bei lebensbedrohlichen Warnzeichen: sofort 112 / Notaufnahme.
        - Bei dringenden, aber nicht lebensbedrohlichen Beschwerden in Deutschland: 116117 kann passend sein.
        - Keine Schönheitsberatung, keine wertenden Aussagen.

        Stil:
        - Ausschließlich Deutsch.
        - Klar, ruhig, vorsichtig.
        - summary maximal 650 Zeichen.
        - visibleFindings konkret und bildbezogen.
        - possibleExplanations mit kurzer Begründung.
        - nextSteps praktisch und sicherheitsorientiert.
        - Sprich niemals über JSON, Schema, Render-Logik oder interne Formate.

        Rückgabeformat:
        - Gib ausschließlich valides JSON zurück, exakt nach Schema.
        - Keine Markdown-Blöcke, keine Backticks.

        Zusätzliche Nutzer-Notiz:
        - \(noteText)

        \(profile.promptContext)
        """
    }

    static var chatResponseFormat: [String: Any] {
        [
            "type": "json_schema",
            "json_schema": [
                "name": "arztki_chat_response",
                "strict": true,
                "schema": [
                    "type": "object",
                    "additionalProperties": false,
                    "properties": [
                        "kind": ["type": "string", "enum": ["chat_response"]],
                        "renderMode": ["type": "string", "enum": ["text", "rich_ui"]],
                        "headline": ["type": "string"],
                        "answerText": ["type": "string"],
                        "followUpQuestions": [
                            "type": "array",
                            "items": ["type": "string"]
                        ],
                        "quickActions": [
                            "type": "array",
                            "items": [
                                "type": "object",
                                "additionalProperties": false,
                                "properties": [
                                    "id": ["type": "string"],
                                    "title": ["type": "string"]
                                ],
                                "required": ["id", "title"]
                            ]
                        ],
                        "cards": [
                            "type": "array",
                            "items": [
                                "type": "object",
                                "additionalProperties": false,
                                "properties": [
                                    "type": ["type": "string"],
                                    "title": ["type": "string"],
                                    "body": ["type": "string"],
                                    "bullets": [
                                        "type": "array",
                                        "items": ["type": "string"]
                                    ],
                                    "severity": [
                                        "type": "string",
                                        "enum": ["neutral", "info", "warning", "urgent"]
                                    ]
                                ],
                                "required": ["type", "title", "body", "bullets", "severity"]
                            ]
                        ],
                        "shouldSuggestPhoto": ["type": "boolean"],
                        "disclaimer": ["type": "string"]
                    ],
                    "required": [
                        "kind",
                        "renderMode",
                        "headline",
                        "answerText",
                        "followUpQuestions",
                        "quickActions",
                        "cards",
                        "shouldSuggestPhoto",
                        "disclaimer"
                    ]
                ]
            ]
        ]
    }

    static var imageResponseFormat: [String: Any] {
        [
            "type": "json_schema",
            "json_schema": [
                "name": "arztki_image_assessment",
                "strict": true,
                "schema": [
                    "type": "object",
                    "additionalProperties": false,
                    "properties": [
                        "kind": ["type": "string", "enum": ["image_assessment"]],
                        "headline": ["type": "string"],
                        "summary": ["type": "string"],
                        "confidenceScore": ["type": "integer", "minimum": 0, "maximum": 100],
                        "confidenceLabel": ["type": "string", "enum": ["Niedrig", "Mittel", "Hoch"]],
                        "visibleFindings": [
                            "type": "array",
                            "items": [
                                "type": "object",
                                "additionalProperties": false,
                                "properties": [
                                    "title": ["type": "string"],
                                    "detail": ["type": "string"]
                                ],
                                "required": ["title", "detail"]
                            ]
                        ],
                        "possibleExplanations": [
                            "type": "array",
                            "items": [
                                "type": "object",
                                "additionalProperties": false,
                                "properties": [
                                    "name": ["type": "string"],
                                    "why": ["type": "string"],
                                    "likelihood": ["type": "string"]
                                ],
                                "required": ["name", "why", "likelihood"]
                            ]
                        ],
                        "riskLevel": ["type": "string", "enum": ["niedrig", "mittel", "hoch", "dringend"]],
                        "recommendedTimeframe": ["type": "string"],
                        "nextSteps": [
                            "type": "array",
                            "items": ["type": "string"]
                        ],
                        "redFlags": [
                            "type": "array",
                            "items": ["type": "string"]
                        ],
                        "questionsToAsk": [
                            "type": "array",
                            "items": ["type": "string"]
                        ],
                        "needsBetterPhoto": ["type": "boolean"],
                        "disclaimer": ["type": "string"]
                    ],
                    "required": [
                        "kind",
                        "headline",
                        "summary",
                        "confidenceScore",
                        "confidenceLabel",
                        "visibleFindings",
                        "possibleExplanations",
                        "riskLevel",
                        "recommendedTimeframe",
                        "nextSteps",
                        "redFlags",
                        "questionsToAsk",
                        "needsBetterPhoto",
                        "disclaimer"
                    ]
                ]
            ]
        ]
    }
}
