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
}
