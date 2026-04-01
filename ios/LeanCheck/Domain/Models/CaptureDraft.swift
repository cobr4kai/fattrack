import Foundation
import UIKit

struct CaptureDraft {
    var frontImage: UIImage?
    var sideImage: UIImage?
    var backImage: UIImage?

    var measurementSystem: MeasurementSystem = .defaultForCurrentLocale
    var heightCmText = ""
    var weightKgText = ""
    var heightFeetText = ""
    var heightInchesText = ""
    var weightPoundsText = ""
    var sex: SexOption = .unspecified
    var ageYearsText = ""
    var waistCmText = ""
    var waistInchesText = ""

    var hasAllPhotos: Bool {
        frontImage != nil && sideImage != nil && backImage != nil
    }

    var hasRequiredInputs: Bool {
        validatedHeightCm != nil && validatedWeightKg != nil
    }

    var hasValidOptionalInputs: Bool {
        hasValidAgeYears && hasValidWaistCm
    }

    var isReadyForAnalysis: Bool {
        hasAllPhotos && hasRequiredInputs && hasValidOptionalInputs
    }

    var inputValidationMessage: String? {
        if !hasValidHeight {
            return measurementSystem == .metric
                ? "Enter a height between 1 and \(Int(InputLimits.heightCmMax)) cm."
                : "Enter height in feet and inches."
        }

        if !hasValidWeight {
            return measurementSystem == .metric
                ? "Enter a weight between 1 and \(Int(InputLimits.weightKgMax)) kg."
                : "Enter a weight between 1 and \(Int(InputLimits.weightPoundsMax)) lb."
        }

        if !hasValidAgeYears {
            return "Enter an age between 1 and \(InputLimits.ageYearsMax), or leave it blank."
        }

        if !hasValidWaist {
            return measurementSystem == .metric
                ? "Enter a waist measurement between 1 and \(Int(InputLimits.waistCmMax)) cm, or leave it blank."
                : "Enter a waist measurement between 1 and \(Int(InputLimits.waistInchesMax)) in, or leave it blank."
        }

        return nil
    }

    mutating func setImage(_ image: UIImage?, for pose: PhotoPose) {
        switch pose {
        case .front:
            frontImage = image
        case .side:
            sideImage = image
        case .back:
            backImage = image
        }
    }

    func image(for pose: PhotoPose) -> UIImage? {
        switch pose {
        case .front:
            return frontImage
        case .side:
            return sideImage
        case .back:
            return backImage
        }
    }

    func makeSubmission() throws -> AnalysisSubmission {
        guard let frontImage, let sideImage, let backImage else {
            throw CaptureValidationError.missingPhotos
        }

        guard let heightCm = validatedHeightCm else {
            throw CaptureValidationError.invalidHeight
        }

        guard let weightKg = validatedWeightKg else {
            throw CaptureValidationError.invalidWeight
        }

        let ageYears = try validatedAgeYears()
        let waistCm = try validatedWaistCm()

        return AnalysisSubmission(
            frontImage: frontImage,
            sideImage: sideImage,
            backImage: backImage,
            heightCm: heightCm,
            weightKg: weightKg,
            sex: sex,
            ageYears: ageYears,
            waistCm: waistCm
        )
    }

    private var hasValidHeight: Bool {
        validatedHeightCm != nil
    }

    private var hasValidWeight: Bool {
        validatedWeightKg != nil
    }

    private var hasValidAgeYears: Bool {
        let trimmedText = ageYearsText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return true }
        guard let ageYears = Int(trimmedText) else { return false }
        return ageYears > 0 && ageYears <= InputLimits.ageYearsMax
    }

    private var hasValidWaist: Bool {
        switch measurementSystem {
        case .metric:
            let trimmedText = waistCmText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedText.isEmpty else { return true }
            guard let waistCm = Double(trimmedText) else { return false }
            return waistCm > 0 && waistCm <= InputLimits.waistCmMax
        case .us:
            let trimmedText = waistInchesText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedText.isEmpty else { return true }
            guard let waistInches = Double(trimmedText) else { return false }
            return waistInches > 0 && waistInches <= InputLimits.waistInchesMax
        }
    }

    private var validatedHeightCm: Double? {
        switch measurementSystem {
        case .metric:
            validatedPositiveDouble(heightCmText, max: InputLimits.heightCmMax)
        case .us:
            guard let feet = Int(heightFeetText.trimmingCharacters(in: .whitespacesAndNewlines)),
                  feet > 0,
                  feet <= InputLimits.heightFeetMax
            else {
                return nil
            }

            let inchesText = heightInchesText.trimmingCharacters(in: .whitespacesAndNewlines)
            let inches = inchesText.isEmpty ? 0 : Int(inchesText)

            guard let inches,
                  inches >= 0,
                  inches <= InputLimits.heightInchesMax
            else {
                return nil
            }

            let totalInches = Double((feet * 12) + inches)
            let heightCm = totalInches * ConversionConstants.centimetersPerInch
            return heightCm <= InputLimits.heightCmMax ? heightCm : nil
        }
    }

    private var validatedWeightKg: Double? {
        switch measurementSystem {
        case .metric:
            validatedPositiveDouble(weightKgText, max: InputLimits.weightKgMax)
        case .us:
            guard let pounds = validatedPositiveDouble(weightPoundsText, max: InputLimits.weightPoundsMax) else {
                return nil
            }

            return pounds / ConversionConstants.poundsPerKilogram
        }
    }

    private func validatedAgeYears() throws -> Int? {
        let trimmedText = ageYearsText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return nil }

        guard let ageYears = Int(trimmedText),
              ageYears > 0,
              ageYears <= InputLimits.ageYearsMax
        else {
            throw CaptureValidationError.invalidAge
        }

        return ageYears
    }

    private func validatedWaistCm() throws -> Double? {
        switch measurementSystem {
        case .metric:
            let trimmedText = waistCmText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedText.isEmpty else { return nil }

            guard let waistCm = Double(trimmedText),
                  waistCm > 0,
                  waistCm <= InputLimits.waistCmMax
            else {
                throw CaptureValidationError.invalidWaist
            }

            return waistCm
        case .us:
            let trimmedText = waistInchesText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedText.isEmpty else { return nil }

            guard let waistInches = Double(trimmedText),
                  waistInches > 0,
                  waistInches <= InputLimits.waistInchesMax
            else {
                throw CaptureValidationError.invalidWaist
            }

            return waistInches * ConversionConstants.centimetersPerInch
        }
    }

    private func validatedPositiveDouble(_ text: String, max: Double) -> Double? {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let value = Double(trimmedText), value > 0, value <= max else {
            return nil
        }

        return value
    }
}

struct AnalysisSubmission {
    let frontImage: UIImage
    let sideImage: UIImage
    let backImage: UIImage
    let heightCm: Double
    let weightKg: Double
    let sex: SexOption
    let ageYears: Int?
    let waistCm: Double?
}

enum CaptureValidationError: LocalizedError {
    case missingPhotos
    case invalidHeight
    case invalidWeight
    case invalidAge
    case invalidWaist

    var errorDescription: String? {
        switch self {
        case .missingPhotos:
            return "Add front, side, and back photos before analyzing."
        case .invalidHeight:
            return "Enter a valid height between 1 and \(Int(InputLimits.heightCmMax)) cm."
        case .invalidWeight:
            return "Enter a valid weight between 1 and \(Int(InputLimits.weightKgMax)) kg."
        case .invalidAge:
            return "Enter an age between 1 and \(InputLimits.ageYearsMax), or leave it blank."
        case .invalidWaist:
            return "Enter a waist measurement between 1 and \(Int(InputLimits.waistCmMax)) cm, or leave it blank."
        }
    }
}

private enum InputLimits {
    static let heightCmMax = 272.0
    static let weightKgMax = 500.0
    static let heightFeetMax = 8
    static let heightInchesMax = 11
    static let weightPoundsMax = 1_100.0
    static let ageYearsMax = 120
    static let waistCmMax = 250.0
    static let waistInchesMax = 98.0
}

private enum ConversionConstants {
    static let centimetersPerInch = 2.54
    static let poundsPerKilogram = 2.2046226218
}

enum MeasurementSystem: String, CaseIterable, Identifiable {
    case metric
    case us

    var id: Self { self }

    var title: String {
        switch self {
        case .metric:
            return "Metric"
        case .us:
            return "US"
        }
    }

    static var defaultForCurrentLocale: MeasurementSystem {
        switch Locale.current.regionCode {
        case "US", "LR", "MM":
            return .us
        default:
            return .metric
        }
    }
}
