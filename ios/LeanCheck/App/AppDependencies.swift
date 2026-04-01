import Foundation

struct AppDependencies {
    let configuration: AppConfiguration
    let photoStorage: PhotoStorage
    let entryStore: EntryStore
    let analysisClient: AnalysisAPIClient

    static let live: AppDependencies = {
        let configuration = AppConfiguration.live
        let photoStorage = PhotoStorage()
        return AppDependencies(
            configuration: configuration,
            photoStorage: photoStorage,
            entryStore: EntryStore(photoStorage: photoStorage),
            analysisClient: AnalysisAPIClient(
                baseURL: configuration.apiBaseURL,
                proofOfWorkDifficulty: configuration.apiProofOfWorkDifficulty,
                appAttestationClient: AppAttestationClient(
                    baseURL: configuration.apiBaseURL,
                    isRequired: configuration.apiRequiresAppAttest
                )
            )
        )
    }()
}
