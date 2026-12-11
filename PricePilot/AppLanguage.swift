import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en", sinhala = "si", tamil = "ta"

    static let storageKey = "appLanguage"

    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }
    var nativeName: String {
        switch self {
        case .english: "English"
        case .sinhala: "සිංහල"
        case .tamil: "தமிழ்"
        }
    }
}
