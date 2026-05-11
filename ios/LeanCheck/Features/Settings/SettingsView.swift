import SwiftData
import SwiftUI

struct SettingsView: View {
    @AppStorage(AppAppearancePreference.storageKey) private var appearancePreference = AppAppearancePreference.defaultValue.rawValue
    @Environment(\.modelContext) private var modelContext
    @Query private var entries: [StoredEntry]
    @State private var isShowingDeleteAllPrompt = false
    @State private var deletionError: String?
    @State private var isShowingDeletionError = false
    @State private var deletionSuccessMessage: String?
    @State private var isShowingDeletionSuccess = false

    let dependencies: AppDependencies

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your data, your device")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text("Photos are used once for analysis. Saved check-ins remain in LeanCheck's private local storage until you delete them.")
                        .font(AppTypography.sans(14))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .heroPanel()

                AppearanceCard(isDarkMode: isDarkModeBinding)

                PrivacyFactRow(
                    symbol: "lock.fill",
                    title: "No ads, no tracking",
                    detail: "Your photos and results are never used for advertising, targeting, or third-party marketing."
                )

                PrivacyFactRow(
                    symbol: "iphone",
                    title: "Stored in-app",
                    detail: "Check-in history stays in app-private storage on your iPhone. Delete any entry whenever you want."
                )

                PrivacyFactRow(
                    symbol: "cross.case.fill",
                    title: "Wellness, not medicine",
                    detail: "These estimates are for tracking trends, not diagnosis, treatment, or medical decisions."
                )

                Rectangle()
                    .fill(AppTheme.divider)
                    .frame(height: 1)
                    .padding(.vertical, 4)

                Button("Delete All Check-In Data", role: .destructive) {
                    isShowingDeleteAllPrompt = true
                }
                .buttonStyle(DestructiveGhostButtonStyle())

                Link("Contact Support", destination: URL(string: "mailto:support@leancheck.app")!)
                    .font(AppTypography.sans(14, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Settings")
        .confirmationDialog("Delete all local data?", isPresented: $isShowingDeleteAllPrompt) {
            Button("Delete All Data", role: .destructive) {
                deleteAll()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes every saved result and all locally stored photos from this device.")
        }
        .alert("Couldn't Delete Local Data", isPresented: $isShowingDeletionError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deletionError ?? "Please try again.")
        }
        .alert("Local Data Deleted", isPresented: $isShowingDeletionSuccess) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deletionSuccessMessage ?? "Your saved entries were removed from LeanCheck.")
        }
    }

    private func deleteAll() {
        do {
            _ = try dependencies.entryStore.deleteAll(entries, context: modelContext)
            deletionSuccessMessage = "All saved results and locally stored photos were removed from LeanCheck."
            isShowingDeletionSuccess = true
        } catch {
            deletionError = error.localizedDescription
            isShowingDeletionError = true
        }
    }

    private var isDarkModeBinding: Binding<Bool> {
        Binding(
            get: { currentAppearance == .dark },
            set: { appearancePreference = $0 ? AppAppearancePreference.dark.rawValue : AppAppearancePreference.light.rawValue }
        )
    }

    private var currentAppearance: AppAppearancePreference {
        AppAppearancePreference(rawValue: appearancePreference) ?? .light
    }
}

private struct AppearanceCard: View {
    @Binding var isDarkMode: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Appearance")
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            Toggle(isOn: $isDarkMode) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Dark mode")
                        .font(AppTypography.sans(15, weight: .semibold))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Switch the rest of LeanCheck between dark and light. Home keeps its signature dark presentation.")
                        .font(AppTypography.sans(13))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .tint(AppTheme.accent)
        }
        .surfaceCard()
    }
}

private struct DestructiveGhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(15, weight: .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.secondaryBackground.opacity(configuration.isPressed ? 0.98 : 1))
            .foregroundStyle(AppTheme.warningTint)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(AppTheme.warningTint.opacity(0.25), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
