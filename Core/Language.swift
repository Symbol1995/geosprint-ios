import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case en, de, ar, fr, es
    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }
    var displayName: String {
        switch self { case .en: return "English"; case .de: return "Deutsch"; case .ar: return "العربية"; case .fr: return "Français"; case .es: return "Español" }
    }
    static func detect() -> Self {
        let language = Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en"
        return AppLanguage(rawValue: language) ?? .en
    }
    func text(_ key: String) -> String {
        if let path = Bundle.main.path(forResource: rawValue, ofType: "lproj"), let bundle = Bundle(path: path) {
            let value = bundle.localizedString(forKey: key, value: nil, table: nil)
            if value != key { return value }
        }
        if let path = Bundle.main.path(forResource: "en", ofType: "lproj"), let bundle = Bundle(path: path) { return bundle.localizedString(forKey: key, value: key, table: nil) }
        return key
    }
    func format(_ key: String, _ values: CVarArg...) -> String { String(format: text(key), locale: locale, arguments: values) }
}
