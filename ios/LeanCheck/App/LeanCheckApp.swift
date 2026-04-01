import SwiftData
import SwiftUI

@main
struct LeanCheckApp: App {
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
        }
        .modelContainer(modelContainer)
    }
}
