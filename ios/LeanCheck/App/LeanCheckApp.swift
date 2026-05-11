import SwiftData
import SwiftUI

@main
struct LeanCheckApp: App {
    @AppStorage(AppAppearancePreference.storageKey) private var appearancePreference = AppAppearancePreference.defaultValue.rawValue
    private let dependencies: AppDependencies
    private let modelContainer: ModelContainer

    init() {
        let dependencies = AppDependencies.live
        dependencies.photoStorage.prepareForLaunch()
        self.dependencies = dependencies

        do {
            modelContainer = try ModelContainer(for: StoredEntry.self)
        } catch {
            fatalError("Failed to create SwiftData container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
                .preferredColorScheme(currentAppearance.colorScheme)
        }
        .modelContainer(modelContainer)
    }

    private var currentAppearance: AppAppearancePreference {
        AppAppearancePreference(rawValue: appearancePreference) ?? .light
    }
}
