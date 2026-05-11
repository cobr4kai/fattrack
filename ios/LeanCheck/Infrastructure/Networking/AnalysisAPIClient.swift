import CryptoKit
import Foundation
import UIKit

struct AnalysisAPIClient {
    let baseURL: URL
    let proofOfWorkDifficulty: Int
    let appAttestationClient: AppAttestationClient

    func analyze(_ submission: AnalysisSubmission) async throws -> AnalysisResponse {
        try await analyze(submission, allowAttestationRecovery: true)
    }

    private func analyze(
        _ submission: AnalysisSubmission,
        allowAttestationRecovery: Bool
    ) async throws -> AnalysisResponse {
        let requestBody = try AnalyzeRequestPayload(submission: submission)
        var request = URLRequest(url: baseURL.appending(path: "/v1/analyze"))
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let requestData = try JSONEncoder().encode(requestBody)
        let canonicalProofData = try requestBody.canonicalProofData()
        request.httpBody = requestData

        let attestationHeaders = try await appAttestationClient.authenticationHeaders(for: canonicalProofData)
        for (field, value) in attestationHeaders {
            request.setValue(value, forHTTPHeaderField: field)
        }

        if proofOfWorkDifficulty > 0 {
            let timestamp = String(Int(Date().timeIntervalSince1970))
            let proofHeaders = try await RequestProofOfWork.make(
                requestBody: canonicalProofData,
                timestamp: timestamp,
                difficultyBits: proofOfWorkDifficulty
            )
            request.setValue(timestamp, forHTTPHeaderField: "X-LeanCheck-Timestamp")
            request.setValue(proofHeaders.nonce, forHTTPHeaderField: "X-LeanCheck-Nonce")
            request.setValue(proofHeaders.proof, forHTTPHeaderField: "X-LeanCheck-Proof")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIClientError.invalidResponse
        }

        guard (200 ..< 300).contains(httpResponse.statusCode) else {
            let serverError = try? JSONDecoder().decode(APIErrorEnvelope.self, from: data)
            let message = serverError?.error ?? "Request failed."

            if allowAttestationRecovery, message.localizedCaseInsensitiveContains("app attest") {
                await appAttestationClient.resetKey()
                return try await analyze(submission, allowAttestationRecovery: false)
            }

            throw APIClientError.server(message: message)
        }

        return try JSONDecoder().decode(AnalysisResponse.self, from: data)
    }
}

private struct RequestProofOfWork {
    let nonce: String
    let proof: String

    static func make(requestBody: Data, timestamp: String, difficultyBits: Int) async throws -> RequestProofOfWork {
        let worker = Task(priority: .userInitiated) {
            var nonce = 0

            while true {
                try Task.checkCancellation()
                let payload = Data(timestamp.utf8) + Data(".".utf8) + Data(String(nonce).utf8) + Data(".".utf8) + requestBody
                let digest = SHA256.hash(data: payload)

                if hasLeadingZeroBits(digest, difficultyBits: difficultyBits) {
                    let proof = digest.map { String(format: "%02x", $0) }.joined()
                    return RequestProofOfWork(nonce: String(nonce), proof: proof)
                }

                nonce += 1
            }
        }

        return try await withTaskCancellationHandler {
            try await worker.value
        } onCancel: {
            worker.cancel()
        }
    }

    private static func hasLeadingZeroBits(_ digest: SHA256Digest, difficultyBits: Int) -> Bool {
        guard difficultyBits > 0 else { return true }

        let bytes = Array(digest)
        let fullBytes = difficultyBits / 8
        let remainingBits = difficultyBits % 8

        guard fullBytes <= bytes.count else {
            return false
        }

        for index in 0..<fullBytes where bytes[index] != 0 {
            return false
        }

        guard remainingBits > 0 else { return true }
        guard fullBytes < bytes.count else { return false }

        let nextByte = bytes[fullBytes]
        let mask = UInt8.max << (8 - remainingBits)
        return (nextByte & mask) == 0
    }
}

private struct AnalyzeRequestPayload: Encodable {
    let images: PosePayloads
    let inputs: InputsPayload
    let client: ClientPayload

    init(submission: AnalysisSubmission) throws {
        images = try PosePayloads(submission: submission)
        inputs = InputsPayload(
            heightCm: submission.heightCm,
            weightKg: submission.weightKg,
            sex: submission.sex.rawValue,
            ageYears: submission.ageYears,
            waistCm: submission.waistCm
        )
        client = ClientPayload(
            platform: "ios",
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0",
            buildNumber: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1",
            locale: Locale.current.identifier,
            timezone: TimeZone.current.identifier
        )
    }

    func canonicalProofData() throws -> Data {
        try JSONEncoder().encode(CanonicalAnalyzeRequestPayload(payload: self))
    }
}

private struct CanonicalAnalyzeRequestPayload: Encodable {
    let images: CanonicalPosePayloads
    let inputs: CanonicalInputsPayload
    let client: CanonicalClientPayload

    init(payload: AnalyzeRequestPayload) {
        images = CanonicalPosePayloads(payload: payload.images)
        inputs = CanonicalInputsPayload(payload: payload.inputs)
        client = CanonicalClientPayload(payload: payload.client)
    }
}

private struct PosePayloads: Encodable {
    let front: ImagePayload
    let side: ImagePayload
    let back: ImagePayload

    init(submission: AnalysisSubmission) throws {
        front = try ImagePayload(image: submission.frontImage, pose: .front)
        side = try ImagePayload(image: submission.sideImage, pose: .side)
        back = try ImagePayload(image: submission.backImage, pose: .back)
    }
}

private struct CanonicalPosePayloads: Encodable {
    let front: CanonicalImagePayload
    let side: CanonicalImagePayload
    let back: CanonicalImagePayload

    init(payload: PosePayloads) {
        front = CanonicalImagePayload(payload: payload.front)
        side = CanonicalImagePayload(payload: payload.side)
        back = CanonicalImagePayload(payload: payload.back)
    }
}

private struct ImagePayload: Encodable {
    let pose: String
    let mimeType: String
    let base64Data: String
    let width: Int
    let height: Int

    init(image: UIImage, pose: PhotoPose) throws {
        let preparedImage = image.normalizedForUpload()

        guard let jpeg = preparedImage.jpegData(compressionQuality: 0.82) else {
            throw APIClientError.encodingFailed
        }

        self.pose = pose.rawValue
        mimeType = "image/jpeg"
        base64Data = jpeg.base64EncodedString()
        width = preparedImage.pixelWidth
        height = preparedImage.pixelHeight
    }
}

private struct CanonicalImagePayload: Encodable {
    let pose: String
    let mimeType: String
    let base64Data: String
    let width: Int
    let height: Int

    init(payload: ImagePayload) {
        pose = payload.pose
        mimeType = payload.mimeType
        base64Data = payload.base64Data
        width = payload.width
        height = payload.height
    }
}

private struct InputsPayload: Encodable {
    let heightCm: Double
    let weightKg: Double
    let sex: String
    let ageYears: Int?
    let waistCm: Double?
}

private struct CanonicalInputsPayload: Encodable {
    let heightCm: Double
    let weightKg: Double
    let sex: String
    let ageYears: Int?
    let waistCm: Double?

    init(payload: InputsPayload) {
        heightCm = payload.heightCm
        weightKg = payload.weightKg
        sex = payload.sex
        ageYears = payload.ageYears
        waistCm = payload.waistCm
    }
}

private struct ClientPayload: Encodable {
    let platform: String
    let appVersion: String
    let buildNumber: String
    let locale: String
    let timezone: String
}

private struct CanonicalClientPayload: Encodable {
    let platform: String
    let appVersion: String
    let buildNumber: String
    let locale: String
    let timezone: String

    init(payload: ClientPayload) {
        platform = payload.platform
        appVersion = payload.appVersion
        buildNumber = payload.buildNumber
        locale = payload.locale
        timezone = payload.timezone
    }
}

private struct APIErrorEnvelope: Decodable {
    let error: String
}

enum APIClientError: LocalizedError {
    case encodingFailed
    case invalidResponse
    case server(message: String)

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            return "LeanCheck could not prepare your images for upload."
        case .invalidResponse:
            return "LeanCheck received an invalid response from the server."
        case let .server(message):
            return message
        }
    }
}

private extension UIImage {
    func normalizedForUpload(maxDimension: CGFloat = 1600) -> UIImage {
        let largestSide = max(size.width, size.height)
        guard largestSide > maxDimension else { return self }

        let scaleRatio = maxDimension / largestSide
        let targetSize = CGSize(width: size.width * scaleRatio, height: size.height * scaleRatio)
        let renderer = UIGraphicsImageRenderer(size: targetSize)

        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    var pixelWidth: Int {
        cgImage?.width ?? Int(size.width * scale)
    }

    var pixelHeight: Int {
        cgImage?.height ?? Int(size.height * scale)
    }
}
