import SwiftData
import SwiftUI

struct EntryDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var isShowingDeletePrompt = false
    @State private var deletionError: String?
    @State private var isShowingDeletionError = false

    let entry: StoredEntry
    let dependencies: AppDependencies

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                EntryHero(entry: entry)

                VStack(alignment: .leading, spacing: 14) {
                    Text("Photos")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 16) {
                            DetailPhotoColumn(
                                title: "Front",
                                relativePath: entry.frontPhotoPath,
                                photoStorage: dependencies.photoStorage
                            )
                            DetailPhotoColumn(
                                title: "Side",
                                relativePath: entry.sidePhotoPath,
                                photoStorage: dependencies.photoStorage
                            )
                            DetailPhotoColumn(
                                title: "Back",
                                relativePath: entry.backPhotoPath,
                                photoStorage: dependencies.photoStorage
                            )
                        }
                    }
                }
                .surfaceCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Inputs")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)
                    DetailLine(label: "Height", value: "\(Int(entry.heightCm.rounded())) cm")
                    DetailLine(label: "Weight", value: "\(Int(entry.weightKg.rounded())) kg")
                    DetailLine(label: "Sex", value: entry.sexRawValue.capitalized)
                    DetailLine(label: "Age", value: entry.ageYears.map(String.init) ?? "Not provided")
                    DetailLine(label: "Waist", value: entry.waistCm.map { "\(Int($0.rounded())) cm" } ?? "Not provided")
                }
                .surfaceCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Notes")
                        .font(AppTypography.sans(11, weight: .semibold))
                        .textCase(.uppercase)
                        .tracking(1.2)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(entry.limitationsText)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text(entry.recaptureGuidanceText)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .surfaceCard()

                Button("Delete Entry", role: .destructive) {
                    isShowingDeletePrompt = true
                }
                .buttonStyle(DestructiveEntryButtonStyle())
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle(entry.createdAt.formatted(date: .abbreviated, time: .omitted))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this entry?", isPresented: $isShowingDeletePrompt) {
            Button("Delete Entry", role: .destructive) {
                deleteEntry()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the local record and stored photos from this device.")
        }
        .alert("Couldn't Delete Entry", isPresented: $isShowingDeletionError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deletionError ?? "Please try again.")
        }
    }

    private func deleteEntry() {
        do {
            _ = try dependencies.entryStore.delete(entry, context: modelContext)
            dismiss()
        } catch {
            deletionError = error.localizedDescription
            isShowingDeletionError = true
        }
    }
}

private struct DetailPhotoColumn: View {
    let title: String
    let relativePath: String
    let photoStorage: PhotoStorage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            LocalPhotoView(relativePath: relativePath, photoStorage: photoStorage, height: 220)
                .frame(width: 164)
        }
    }
}

private struct EntryHero: View {
    let entry: StoredEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(entry.createdAt.formatted(date: .abbreviated, time: .omitted))
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.1)
                .foregroundStyle(AppTheme.textSecondary)

            if let midpoint = entry.midpoint {
                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text("\(Int(midpoint.rounded()))")
                        .font(AppTypography.display(64, weight: .medium))
                    Text("%")
                        .font(AppTypography.sans(24, weight: .light))
                        .foregroundStyle(AppTheme.textSecondary)
                }
            } else {
                Text(entry.displayRange)
                    .font(AppTypography.display(40, weight: .medium))
            }

            ConfidenceMeter(level: entry.confidence)

            Text(entry.summaryText)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .heroPanel()
    }
}

private struct DetailLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(AppTypography.sans(13, weight: .medium))
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

private struct DestructiveEntryButtonStyle: ButtonStyle {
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
