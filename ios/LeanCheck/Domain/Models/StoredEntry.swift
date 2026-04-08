import Foundation
import SwiftData

struct EstimatedMassBreakdown: Equatable {
    let leanMassPounds: Double
    let fatMassPounds: Double

    var leanMassRoundedPounds: Int {
        Int(leanMassPounds.rounded())
    }

    var fatMassRoundedPounds: Int {
        Int(fatMassPounds.rounded())
    }
}

@Model
final class StoredEntry {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var heightCm: Double
    var weightKg: Double
    var sexRawValue: String
    var ageYears: Int?
    var waistCm: Double?
    var confidenceRawValue: String
    var rangeLow: Double?
    var rangeHigh: Double?
    var summaryText: String
    var limitationsText: String
    var recaptureGuidanceText: String
    var qualityPass: Bool
    var qualityIssues: [String]
    var frontPhotoPath: String
    var sidePhotoPath: String
    var backPhotoPath: String

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        heightCm: Double,
        weightKg: Double,
        sexRawValue: String,
        ageYears: Int?,
        waistCm: Double?,
        confidenceRawValue: String,
        rangeLow: Double?,
        rangeHigh: Double?,
        summaryText: String,
        limitationsText: String,
        recaptureGuidanceText: String,
        qualityPass: Bool,
        qualityIssues: [String],
        frontPhotoPath: String,
        sidePhotoPath: String,
        backPhotoPath: String
    ) {
        self.id = id
        self.createdAt = createdAt
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.sexRawValue = sexRawValue
        self.ageYears = ageYears
        self.waistCm = waistCm
        self.confidenceRawValue = confidenceRawValue
        self.rangeLow = rangeLow
        self.rangeHigh = rangeHigh
        self.summaryText = summaryText
        self.limitationsText = limitationsText
        self.recaptureGuidanceText = recaptureGuidanceText
        self.qualityPass = qualityPass
        self.qualityIssues = qualityIssues
        self.frontPhotoPath = frontPhotoPath
        self.sidePhotoPath = sidePhotoPath
        self.backPhotoPath = backPhotoPath
    }

    var confidence: ConfidenceLevel {
        ConfidenceLevel(rawValue: confidenceRawValue) ?? .low
    }

    var midpoint: Double? {
        guard let rangeLow, let rangeHigh else {
            return nil
        }

        return (rangeLow + rangeHigh) / 2
    }

    var estimatedMassBreakdownPounds: EstimatedMassBreakdown? {
        guard let midpoint else {
            return nil
        }

        let weightPounds = weightKg * 2.20462
        let fatMassPounds = weightPounds * (midpoint / 100)
        let leanMassPounds = weightPounds - fatMassPounds

        return EstimatedMassBreakdown(
            leanMassPounds: leanMassPounds,
            fatMassPounds: fatMassPounds
        )
    }

    var displayRange: String {
        guard let rangeLow, let rangeHigh else {
            return "No estimate"
        }

        return "\(Int(rangeLow.rounded()))-\(Int(rangeHigh.rounded()))%"
    }
}
