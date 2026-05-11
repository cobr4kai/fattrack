import SwiftUI

enum AppAppearancePreference: String {
    static let storageKey = "appAppearancePreference"
    static let defaultValue: AppAppearancePreference = .light

    case dark
    case light

    var colorScheme: ColorScheme {
        switch self {
        case .dark:
            return .dark
        case .light:
            return .light
        }
    }
}
