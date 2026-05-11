import Foundation

struct AnalysisResponse: Codable {
    let qualityPass: Bool
    let qualityIssues: [String]
    let bodyFatRangeLow: Double?
    let bodyFatRangeHigh: Double?
    let confidence: ConfidenceLevel
    let explanationBullets: [String]
    let summary: String
    let limitations: String
    let recaptureGuidance: String

    enum CodingKeys: String, CodingKey {
        case qualityPass = "quality_pass"
        case qualityIssues = "quality_issues"
        case bodyFatRangeLow = "body_fat_range_low"
        case bodyFatRangeHigh = "body_fat_range_high"
        case confidence
        case explanationBullets = "explanation_bullets"
        case summary
        case limitations
        case recaptureGuidance = "recapture_guidance"
    }

    var formattedRange: String {
        guard let low = bodyFatRangeLow, let high = bodyFatRangeHigh else {
            return "No estimate"
        }

        return "\(Int(low.rounded()))-\(Int(high.rounded()))%"
    }
}
