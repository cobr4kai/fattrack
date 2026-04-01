import Foundation

struct AppConfiguration {
    let apiBaseURL: URL
    let apiProofOfWorkDifficulty: Int
    let apiRequiresAppAttest: Bool

    static let live = AppConfiguration(
        apiBaseURL: URL(
            string: Bundle.main.object(forInfoDictionaryKey: "APIBaseURL") as? String ?? "https://api.leancheck.app"
        ) ?? URL(string: "https://api.leancheck.app")!,
        apiProofOfWorkDifficulty: Bundle.main.object(forInfoDictionaryKey: "APIPoWDifficulty") as? Int ?? 16,
        apiRequiresAppAttest: Bundle.main.object(forInfoDictionaryKey: "APIRequiresAppAttest") as? Bool ?? true
    )
}
