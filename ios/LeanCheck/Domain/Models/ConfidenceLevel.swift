import Foundation

enum ConfidenceLevel: String, Codable {
    case low
    case medium
    case high

    var title: String {
        rawValue.capitalized
    }
}

