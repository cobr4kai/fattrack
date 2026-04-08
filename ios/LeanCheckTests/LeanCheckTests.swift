import Testing
@testable import LeanCheck

struct LeanCheckTests {
    @Test
    func midpointUsesAverageOfRangeBounds() {
        let entry = StoredEntry(
            heightCm: 177,
            weightKg: 82,
            sexRawValue: "male",
            ageYears: 33,
            waistCm: 86,
            confidenceRawValue: "medium",
            rangeLow: 18,
            rangeHigh: 22,
            summaryText: "Summary",
            limitationsText: "Limitations",
            recaptureGuidanceText: "Guidance",
            qualityPass: true,
            qualityIssues: [],
            frontPhotoPath: "sample/front.jpg",
            sidePhotoPath: "sample/side.jpg",
            backPhotoPath: "sample/back.jpg"
        )

        #expect(entry.midpoint == 20)
    }

    @Test
    func estimatedMassBreakdownUsesWeightAndBodyFatMidpoint() {
        let entry = StoredEntry(
            heightCm: 177,
            weightKg: 82,
            sexRawValue: "male",
            ageYears: 33,
            waistCm: 86,
            confidenceRawValue: "medium",
            rangeLow: 18,
            rangeHigh: 22,
            summaryText: "Summary",
            limitationsText: "Limitations",
            recaptureGuidanceText: "Guidance",
            qualityPass: true,
            qualityIssues: [],
            frontPhotoPath: "sample/front.jpg",
            sidePhotoPath: "sample/side.jpg",
            backPhotoPath: "sample/back.jpg"
        )

        let breakdown = try #require(entry.estimatedMassBreakdownPounds)

        #expect(breakdown.leanMassRoundedPounds == 145)
        #expect(breakdown.fatMassRoundedPounds == 36)
    }

    @Test
    func estimatedMassBreakdownIsNilWithoutValidRange() {
        let entry = StoredEntry(
            heightCm: 177,
            weightKg: 82,
            sexRawValue: "male",
            ageYears: 33,
            waistCm: 86,
            confidenceRawValue: "medium",
            rangeLow: nil,
            rangeHigh: nil,
            summaryText: "Summary",
            limitationsText: "Limitations",
            recaptureGuidanceText: "Guidance",
            qualityPass: true,
            qualityIssues: [],
            frontPhotoPath: "sample/front.jpg",
            sidePhotoPath: "sample/side.jpg",
            backPhotoPath: "sample/back.jpg"
        )

        #expect(entry.estimatedMassBreakdownPounds == nil)
    }
}
