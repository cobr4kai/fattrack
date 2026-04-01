import Foundation
import SwiftData
import SwiftUI

struct ResultsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \StoredEntry.createdAt, order: .reverse) private var existingEntries: [StoredEntry]
    @State private var saveError: String?
    @State private var isShowingSaveError = false
    @State private var isShowingSaveSuccess = false
    @State private var hasSaved = false

    let submission: AnalysisSubmission
    let response: AnalysisResponse
    let dependencies: AppDependencies
    let onDone: () -> Void
    let onRetake: () -> Void

    private var latestMidpointText: String {
        guard let midpoint = response.midpoint else {
            return "--"
        }

        return "\(Int(midpoint.rounded()))"
    }

    private var vsLastText: String {
        guard
            let current = response.midpoint,
            let previous = existingEntries.first?.midpoint
        else {
            return "New"
        }

        let delta = current - previous
        let sign = delta < 0 ? "-" : delta > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", abs(delta)))%"
    }

    private var vsFirstText: String {
        guard
            let current = response.midpoint,
            let first = existingEntries.last?.midpoint
        else {
            return "--"
        }

        let delta = current - first
        let sign = delta < 0 ? "-" : delta > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", abs(delta)))%"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if response.qualityPass {
                    ResultMetricCard(
                        dateText: Date.now.formatted(date: .abbreviated, time: .omitted),
                        midpointText: latestMidpointText,
                        summary: response.summary,
                        changeText: existingEntries.isEmpty ? nil : "Trend over time matters more than one result."
                    )

                    VStack(alignment: .leading, spacing: 12) {
                        Text("How confident?")
                            .font(AppTypography.sans(11, weight: .semibold))
                            .textCase(.uppercase)
                            .tracking(1.2)
                            .foregroundStyle(AppTheme.textSecondary)

                        ConfidenceMeter(level: response.confidence)

                        Text(response.limitations)
                            .font(AppTypography.sans(13))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .surfaceCard()

                    HStack(spacing: 12) {
                        MetricStatCard(label: "vs last check", value: vsLastText, detail: nil, valueColor: AppTheme.quietTint)
                        MetricStatCard(label: "vs Jan", value: vsFirstText, detail: nil, valueColor: AppTheme.quietTint)
                    }

                    if !response.qualityIssues.isEmpty {
                        NotesCard(title: "Keep this setup", message: response.qualityIssues.joined(separator: ", "))
                    }
                } else {
                    FailedResultCard(
                        summary: response.summary,
                        guidance: response.recaptureGuidance,
                        issues: response.qualityIssues
                    )
                }

                if response.qualityPass {
                    Button(hasSaved ? "Saved" : "Save Result") {
                        saveResult()
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(hasSaved)

                    Button("Retake") {
                        onRetake()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                } else {
                    Button("Retake Photos") {
                        onRetake()
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Button("Close") {
                        onDone()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }

                Text("Wellness tracking only. Not for diagnosis, treatment, or medical decisions.")
                    .font(AppTypography.sans(12))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Couldn't Save", isPresented: $isShowingSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "Please try again.")
        }
        .alert("Saved To History", isPresented: $isShowingSaveSuccess) {
            Button("Done") {
                onDone()
            }
        } message: {
            Text("This estimate is now in your local history so you can compare it later.")
        }
    }

    private func saveResult() {
        do {
            _ = try dependencies.entryStore.save(
                submission: submission,
                response: response,
                context: modelContext
            )
            hasSaved = true
            isShowingSaveSuccess = true
        } catch {
            saveError = error.localizedDescription
            isShowingSaveError = true
        }
    }
}

private struct ResultMetricCard: View {
    let dateText: String
    let midpointText: String
    let summary: String
    let changeText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(dateText) estimate")
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(midpointText)
                    .font(AppTypography.display(72, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("%")
                    .font(AppTypography.sans(26, weight: .light))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Text(summary)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)

            if let changeText {
                DeltaPill(text: changeText)
            }
        }
        .heroPanel()
    }
}

private struct NotesCard: View {
    let title: String
    let message: String

    var bodyView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            Text(message)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .surfaceCard()
    }

    var body: some View { bodyView }
}

private struct FailedResultCard: View {
    let summary: String
    let guidance: String
    let issues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recapture needed")
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            Text("No estimate")
                .font(AppTypography.display(42, weight: .medium))
                .foregroundStyle(AppTheme.textPrimary)

            Text(summary)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)

            if !issues.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(issues, id: \.self) { issue in
                        Text("- \(issue)")
                            .font(AppTypography.sans(13))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }

            Text(guidance)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .heroPanel()
    }
}

private extension AnalysisResponse {
    var midpoint: Double? {
        guard let bodyFatRangeLow, let bodyFatRangeHigh else {
            return nil
        }

        return (bodyFatRangeLow + bodyFatRangeHigh) / 2
    }
}
