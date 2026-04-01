import Foundation

enum PhotoPose: String, CaseIterable, Codable, Identifiable {
    case front
    case side
    case back

    var id: String { rawValue }

    var title: String {
        switch self {
        case .front:
            return "Front"
        case .side:
            return "Side"
        case .back:
            return "Back"
        }
    }

    var guidance: String {
        switch self {
        case .front:
            return "Stand tall with arms relaxed and your full torso in frame."
        case .side:
            return "Turn 90 degrees, keep a neutral posture, and keep the same distance."
        case .back:
            return "Face away from the camera with shoulders relaxed and full torso visible."
        }
    }
}

