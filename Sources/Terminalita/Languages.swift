import Foundation

struct Language {
    let id: String
    let displayName: String
    let voice: String
    let fallbackVoice: String
}

enum Languages {
    /// Canonical order — word cards and the preferences list follow it.
    static let all: [Language] = [
        Language(id: "es", displayName: "ESPAÑOL", voice: "es-MX", fallbackVoice: "es-ES"),
        Language(id: "en", displayName: "ENGLISH", voice: "en-US", fallbackVoice: "en-GB"),
        Language(id: "fr", displayName: "FRANÇAIS", voice: "fr-FR", fallbackVoice: "fr-CA"),
        Language(id: "de", displayName: "DEUTSCH", voice: "de-DE", fallbackVoice: "de-AT"),
        Language(id: "it", displayName: "ITALIANO", voice: "it-IT", fallbackVoice: "it-IT"),
        Language(id: "pt", displayName: "PORTUGUÊS", voice: "pt-BR", fallbackVoice: "pt-PT"),
    ]

    static let maxSelected = 5
    static let defaultSelection = ["es", "en", "fr"]
    private static let defaultsKey = "wordLanguages"

    /// Which languages the word cards use, stored in the app's own user
    /// defaults. The app's only other stored setting is the last mode used.
    static var selectedIDs: [String] {
        get {
            let stored = UserDefaults.standard.stringArray(forKey: defaultsKey) ?? defaultSelection
            let valid = stored.filter { id in all.contains { $0.id == id } }
            return valid.isEmpty ? defaultSelection : valid
        }
        set {
            UserDefaults.standard.set(newValue, forKey: defaultsKey)
        }
    }

    /// Selected languages in canonical display order.
    static func selected() -> [Language] {
        let ids = selectedIDs
        return all.filter { ids.contains($0.id) }
    }
}
