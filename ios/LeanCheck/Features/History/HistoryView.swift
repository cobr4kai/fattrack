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

                    historyTable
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

    private var historyTable: some View {
        VStack(spacing: 0) {
            HistoryTableHeaderRow()

            ForEach(entries) { entry in
                Rectangle()
                    .fill(AppTheme.divider)
                    .frame(height: 1)

                NavigationLink {
                    EntryDetailView(entry: entry, dependencies: dependencies)
                } label: {
                    HistoryTableRow(entry: entry)
                }
                .buttonStyle(.plain)
            }
        }
        .surfaceCard()
    }
}

private enum HistoryTableMetrics {
    static let dateWidth: CGFloat = 72
    static let bodyFatWidth: CGFloat = 50
    static let leanWidth: CGFloat = 70
    static let fatWidth: CGFloat = 70
}

private struct HistoryTableHeaderRow: View {
    var body: some View {
        HStack(spacing: 0) {
            HistoryTableHeaderCell(label: "Date", width: HistoryTableMetrics.dateWidth, alignment: .leading)
            HistoryTableHeaderCell(label: "BF %", width: HistoryTableMetrics.bodyFatWidth, alignment: .leading)
            HistoryTableHeaderCell(label: "Lean", width: HistoryTableMetrics.leanWidth, alignment: .trailing)
            HistoryTableHeaderCell(label: "Fat", width: HistoryTableMetrics.fatWidth, alignment: .trailing)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
    }
}

private struct HistoryTableHeaderCell: View {
    let label: String
    let width: CGFloat
    let alignment: Alignment

    var body: some View {
        Text(label)
            .font(AppTypography.sans(11, weight: .semibold))
            .textCase(.uppercase)
            .tracking(1.2)
            .foregroundStyle(AppTheme.textSecondary)
            .frame(width: width, alignment: alignment)
    }
}

private struct HistoryTableRow: View {
    let entry: StoredEntry

    private var bodyFatText: String {
        guard let midpoint = entry.midpoint else {
            return "--"
        }

        return "\(Int(midpoint.rounded()))%"
    }

    private var leanMassText: String {
        guard let breakdown = entry.estimatedMassBreakdownPounds else {
            return "--"
        }

        return "\(breakdown.leanMassRoundedPounds) lb"
    }

    private var fatMassText: String {
        guard let breakdown = entry.estimatedMassBreakdownPounds else {
            return "--"
        }

        return "\(breakdown.fatMassRoundedPounds) lb"
    }

    var body: some View {
        HStack(spacing: 0) {
            HistoryTableValueCell(
                text: entry.createdAt.formatted(.dateTime.month(.abbreviated).day()),
                width: HistoryTableMetrics.dateWidth,
                alignment: .leading
            )
            HistoryTableValueCell(
                text: bodyFatText,
                width: HistoryTableMetrics.bodyFatWidth,
                alignment: .leading,
                isPrimary: true
            )
            HistoryTableValueCell(
                text: leanMassText,
                width: HistoryTableMetrics.leanWidth,
                alignment: .trailing,
                isPrimary: true
            )
            HistoryTableValueCell(
                text: fatMassText,
                width: HistoryTableMetrics.fatWidth,
                alignment: .trailing,
                isPrimary: true
            )
            Spacer(minLength: 0)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

private struct HistoryTableValueCell: View {
    let text: String
    let width: CGFloat
    let alignment: Alignment
    var isPrimary = false

    var body: some View {
        Text(text)
            .font(isPrimary ? AppTypography.sans(13, weight: .semibold) : AppTypography.sans(12))
            .foregroundStyle(isPrimary ? AppTheme.textPrimary : AppTheme.textSecondary)
            .frame(width: width, alignment: alignment)
    }
}
