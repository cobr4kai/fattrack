import Foundation

enum SexOption: String, CaseIterable, Codable, Identifiable {
    case female
    case male
    case unspecified

    var id: String { rawValue }

    var title: String {
        switch self {
        case .female:
            return "Female"
        case .male:
            return "Male"
        case .unspecified:
            return "Prefer not to say"
        }
    }
}

