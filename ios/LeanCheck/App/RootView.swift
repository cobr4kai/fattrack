import SwiftData
import SwiftUI

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var selectedTab: AppTab = .track
    @State private var isShowingCapture = false
    @State private var shouldStartCaptureAfterOnboarding = false

    let dependencies: AppDependencies

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TrackHomeView {
                    presentCapture()
                }
            }
            .environment(\.colorScheme, .dark)
            .tabItem {
                Label("Home", systemImage: "house")
            }
            .tag(AppTab.track)

            NavigationStack {
                HistoryView(dependencies: dependencies) {
                    selectedTab = .track
                    isShowingCapture = true
                }
            }
            .tabItem {
                Label("History", systemImage: "chart.line.uptrend.xyaxis")
            }
            .tag(AppTab.history)

            NavigationStack {
                SettingsView(dependencies: dependencies)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape")
            }
            .tag(AppTab.settings)
        }
        .tint(AppTheme.accent)
        .sheet(isPresented: $isShowingCapture) {
            NavigationStack {
                CaptureFlowView(dependencies: dependencies)
            }
        }
        .onChange(of: hasCompletedOnboarding) { _, hasCompleted in
            guard hasCompleted, shouldStartCaptureAfterOnboarding else { return }

            shouldStartCaptureAfterOnboarding = false
            selectedTab = .track

            DispatchQueue.main.async {
                presentCapture()
            }
        }
        .fullScreenCover(isPresented: onboardingPresentation) {
            OnboardingFlowView {
                shouldStartCaptureAfterOnboarding = true
                hasCompletedOnboarding = true
            }
            .interactiveDismissDisabled()
        }
    }

    private var onboardingPresentation: Binding<Bool> {
        Binding(
            get: { !hasCompletedOnboarding },
            set: { _ in }
        )
    }

    private func presentCapture() {
        selectedTab = .track
        isShowingCapture = true
    }
}

private enum AppTab: Hashable {
    case track
    case history
    case settings
}
