import CryptoKit
import DeviceCheck
import Foundation

actor AppAttestationClient {
    private enum Constants {
        static let challengePath = "/v1/app-attest/challenge"
        static let verifyPath = "/v1/app-attest/verify"
        static let keyIDStorageKey = "LeanCheck.AppAttestKeyID"
    }

    private let baseURL: URL
    private let isRequired: Bool
    private let session: URLSession
    private let userDefaults: UserDefaults

    init(
        baseURL: URL,
        isRequired: Bool,
        session: URLSession = .shared,
        userDefaults: UserDefaults = .standard
    ) {
        self.baseURL = baseURL
        self.isRequired = isRequired
        self.session = session
        self.userDefaults = userDefaults
    }

    func authenticationHeaders(for payload: Data) async throws -> [String: String] {
        guard isRequired else {
            return [:]
        }

        let service = DCAppAttestService.shared
        guard service.isSupported else {
            throw AppAttestationError.notSupported
        }

        let keyID = try await ensuredKeyID(service: service)
        let challenge = try await fetchChallenge()
        let signedPayload = Data(challenge.utf8) + Data(".".utf8) + payload
        let clientDataHash = Data(SHA256.hash(data: signedPayload))
        let assertion = try await service.generateAssertion(keyID, clientDataHash: clientDataHash)

        return [
            "X-LeanCheck-App-Attest-Key-ID": keyID,
            "X-LeanCheck-App-Attest-Challenge": challenge,
            "X-LeanCheck-App-Attest-Assertion": assertion.base64EncodedString()
        ]
    }

    func resetKey() {
        userDefaults.removeObject(forKey: Constants.keyIDStorageKey)
    }

    private func ensuredKeyID(service: DCAppAttestService) async throws -> String {
        if let existingKeyID = userDefaults.string(forKey: Constants.keyIDStorageKey) {
            return existingKeyID
        }

        let challenge = try await fetchChallenge()
        let keyID = try await service.generateKey()
        let challengeHash = Data(SHA256.hash(data: Data(challenge.utf8)))
        let attestation = try await service.attestKey(keyID, clientDataHash: challengeHash)

        var request = URLRequest(url: baseURL.appending(path: Constants.verifyPath))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            AttestationVerificationRequest(
                keyId: keyID,
                challenge: challenge,
                attestation: attestation.base64EncodedString()
            )
        )

        let (_, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 else {
            throw AppAttestationError.verificationFailed
        }

        userDefaults.set(keyID, forKey: Constants.keyIDStorageKey)
        return keyID
    }

    private func fetchChallenge() async throws -> String {
        let (data, response) = try await session.data(from: baseURL.appending(path: Constants.challengePath))

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AppAttestationError.challengeFailed
        }

        return try JSONDecoder().decode(ChallengeEnvelope.self, from: data).challenge
    }
}

private struct ChallengeEnvelope: Decodable {
    let challenge: String
}

private struct AttestationVerificationRequest: Encodable {
    let keyId: String
    let challenge: String
    let attestation: String
}

enum AppAttestationError: LocalizedError {
    case notSupported
    case challengeFailed
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .notSupported:
            return "LeanCheck requires Apple App Attest on this device before analysis can continue."
        case .challengeFailed:
            return "LeanCheck couldn't start secure device verification. Please try again."
        case .verificationFailed:
            return "LeanCheck couldn't verify this device with Apple App Attest. Please try again."
        }
    }
}
