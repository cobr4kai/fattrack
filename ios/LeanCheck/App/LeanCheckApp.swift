import SwiftData
import SwiftUI

@main
struct LeanCheckApp: App {
    @AppStorage(AppAppearancePreference.storageKey) private var appearancePreference = AppAppearancePreference.defaultValue.rawValue
    private let dependencies = AppDependencies.live
    private let modelContainer: ModelContainer

    init() {
        dependencies.photoStorage.prepareForLaunch()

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
