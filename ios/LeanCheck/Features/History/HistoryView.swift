import Charts
import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(sort: \StoredEntry.createdAt, order: .reverse) private var entries: [StoredEntry]

    let dependencies: AppDependencies
    let onCreateEstimate: () -> Void

    private var chartEntries: [StoredEntry] {
        Array(entries.reversed())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if entries.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("No trend yet")
                            .font(AppTypography.display(28, weight: .medium))
                            .foregroundStyle(AppTheme.textPrimary)

                        Text("Your saved check-ins will stack into a simple trend here.")
                            .font(AppTypography.sans(13))
                            .foregroundStyle(AppTheme.textSecondary)

                        Button("Create First Check-In") {
                            onCreateEstimate()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    .heroPanel()
                } else {
                    historyChart

                    LazyVStack(spacing: 12) {
                        ForEach(entries) { entry in
                            NavigationLink {
                                EntryDetailView(entry: entry, dependencies: dependencies)
                            } label: {
                                HistoryRow(entry: entry)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("History")
    }

    private var historyChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(dateSpanTitle)
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            Chart(chartEntries) { entry in
                if let midpoint = entry.midpoint {
                    AreaMark(
                        x: .value("Date", entry.createdAt),
                        y: .value("Midpoint", midpoint)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.accent.opacity(0.22), AppTheme.accent.opacity(0.01)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Date", entry.createdAt),
                        y: .value("Midpoint", midpoint)
                    )
                    .foregroundStyle(AppTheme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", entry.createdAt),
                        y: .value("Midpoint", midpoint)
                    )
                    .foregroundStyle(entry.id == entries.first?.id ? AppTheme.accent : AppTheme.panelBackground)
                    .symbolSize(entry.id == entries.first?.id ? 70 : 46)
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: min(chartEntries.count, 4))) { value in
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day(), centered: true)
                        .font(AppTypography.sans(10))
                        .foregroundStyle(AppTheme.textDim)
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0))
                    AxisTick(stroke: StrokeStyle(lineWidth: 0))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                    AxisValueLabel {
                        if let doubleValue = value.as(Double.self) {
                            Text("\(Int(doubleValue.rounded()))%")
                                .font(AppTypography.sans(10))
                                .foregroundStyle(AppTheme.textDim)
                        }
                    }
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(AppTheme.divider)
                    AxisTick(stroke: StrokeStyle(lineWidth: 0))
                }
            }
            .chartLegend(.hidden)
            .frame(height: 200)
        }
        .surfaceCard()
    }

    private var dateSpanTitle: String {
        guard let oldest = chartEntries.first?.createdAt, let newest = chartEntries.last?.createdAt else {
            return "Trend"
        }

        return "\(oldest.formatted(.dateTime.month(.abbreviated))) to \(newest.formatted(.dateTime.month(.abbreviated)))"
    }
}

private struct HistoryRow: View {
    let entry: StoredEntry

    private var badgeColor: Color {
        switch entry.confidence {
        case .high:
            return AppTheme.quietTint
        case .medium:
            return AppTheme.warningTint
        case .low:
            return AppTheme.textSecondary
        }
    }

    private var badgeBackground: Color {
        switch entry.confidence {
        case .high:
            return AppTheme.successBackground
        case .medium:
            return AppTheme.warningBackground
        case .low:
            return AppTheme.secondaryBackground
        }
    }

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.createdAt.formatted(.dateTime.month(.abbreviated).day()))
                    .font(AppTypography.sans(12, weight: .semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(AppTheme.textSecondary)

                if let midpoint = entry.midpoint {
                    Text("\(Int(midpoint.rounded()))%")
                        .font(AppTypography.display(26, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)
                } else {
                    Text(entry.displayRange)
                        .font(AppTypography.display(22, weight: .medium))
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }

            Spacer()

            Text("\(entry.confidence.title) conf.")
                .font(AppTypography.sans(11, weight: .semibold))
                .foregroundStyle(badgeColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(badgeBackground)
                .clipShape(Capsule())
        }
        .surfaceCard()
    }
}
