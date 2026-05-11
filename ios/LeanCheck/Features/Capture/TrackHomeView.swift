import SwiftData
import SwiftUI

struct TrackHomeView: View {
    @Query(sort: \StoredEntry.createdAt, order: .reverse) private var entries: [StoredEntry]
    @State private var selectedWindow: TrendWindow = .month

    let onCreateEstimate: () -> Void

    private var latestEntry: StoredEntry? {
        entries.first
    }

    private var trendData: [TrendDatum] {
        guard let referenceDate = latestTrendEntry?.createdAt else {
            return selectedWindow.sampleData
        }

        let filteredEntries = entries
            .filter { entry in
                guard entry.midpoint != nil else {
                    return false
                }

                return selectedWindow.contains(entry.createdAt, relativeTo: referenceDate)
            }
            .sorted(by: { $0.createdAt < $1.createdAt })

        let data = filteredEntries.compactMap { entry -> TrendDatum? in
            guard let midpoint = entry.midpoint else {
                return nil
            }

            return TrendDatum(
                id: entry.id,
                label: selectedWindow.label(for: entry.createdAt),
                value: midpoint,
                isLatest: entry.id == latestTrendEntry?.id
            )
        }

        if data.isEmpty {
            return selectedWindow.sampleData
        }

        return Array(data.suffix(selectedWindow.maxPoints))
    }

    private var latestTrendEntry: StoredEntry? {
        entries.first(where: { $0.midpoint != nil })
    }

    private var latestMidpointText: String {
        guard let midpoint = latestEntry?.midpoint else {
            return "19"
        }

        return "\(Int(midpoint.rounded()))"
    }

    private var changeText: String? {
        guard
            let latest = latestEntry?.midpoint,
            let earliest = trendData.first?.value,
            trendData.count > 1
        else {
            return entries.isEmpty ? "Preview trend" : nil
        }

        let delta = latest - earliest
        let rounded = abs(Int(delta.rounded()))
        if rounded == 0 {
            return "Steady since \(trendData.first?.label ?? "start")"
        }

        let direction = delta < 0 ? "Down" : "Up"
        return "\(direction) \(rounded) pt\(rounded == 1 ? "" : "s") since \(trendData.first?.label ?? "start")"
    }

    private var homeMassBreakdown: HomeMassBreakdown {
        if let breakdown = latestEntry?.estimatedMassBreakdownPounds {
            return HomeMassBreakdown(
                leanMassText: "\(breakdown.leanMassRoundedPounds) lb",
                fatMassText: "\(breakdown.fatMassRoundedPounds) lb"
            )
        }

        return .sample
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HomeMetricCard(
                    midpointText: latestMidpointText,
                    changeText: changeText
                )

                TrendChartCard(
                    trendData: trendData,
                    selectedWindow: selectedWindow,
                    onSelectWindow: { selectedWindow = $0 }
                )

                HStack(spacing: 12) {
                    MetricStatCard(
                        label: "Lean mass",
                        value: homeMassBreakdown.leanMassText,
                        detail: "estimated"
                    )

                    MetricStatCard(
                        label: "Fat mass",
                        value: homeMassBreakdown.fatMassText,
                        detail: "estimated"
                    )
                }

                Button(entries.isEmpty ? "Start First Check-In" : "New Check-In") {
                    onCreateEstimate()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(20)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("Home")
    }
}

private struct HomeMetricCard: View {
    let midpointText: String
    let changeText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's estimate")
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

            if let changeText {
                DeltaPill(text: changeText, tone: .positive)
            }
        }
        .heroPanel()
    }
}

private struct TrendChartCard: View {
    let trendData: [TrendDatum]
    let selectedWindow: TrendWindow
    let onSelectWindow: (TrendWindow) -> Void

    private var latestText: String {
        guard let latest = trendData.last?.value else {
            return "19%"
        }

        return "\(Int(latest.rounded()))%"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                Text("Trend")
                    .font(AppTypography.sans(11, weight: .semibold))
                    .textCase(.uppercase)
                    .tracking(1.2)
                    .foregroundStyle(AppTheme.textSecondary)

                Spacer()

                HStack(spacing: 6) {
                    ForEach(TrendWindow.allCases) { window in
                        Button(window.shortTitle) {
                            onSelectWindow(window)
                        }
                        .buttonStyle(TrendWindowButtonStyle(isSelected: window == selectedWindow))
                    }
                }
            }

            TrendAreaPlot(trendData: trendData, latestValueText: latestText)
                .frame(height: 178)
        }
        .surfaceCard()
    }
}

private struct TrendAreaPlot: View {
    let trendData: [TrendDatum]
    let latestValueText: String

    var body: some View {
        GeometryReader { geometry in
            let chartFrame = CGRect(x: 0, y: 4, width: geometry.size.width, height: geometry.size.height - 28)
            let points = chartPoints(in: chartFrame)
            let latestPoint = points.last

            ZStack(alignment: .topLeading) {
                grid(frame: chartFrame)

                if points.count > 1 {
                    areaPath(points: points, frame: chartFrame)
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent.opacity(0.22), AppTheme.accent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                    linePath(points: points)
                        .stroke(AppTheme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }

                ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                    let isLatest = index == points.count - 1

                    Circle()
                        .fill(isLatest ? AppTheme.accent : AppTheme.panelBackground)
                        .frame(width: isLatest ? 10 : 8, height: isLatest ? 10 : 8)
                        .overlay {
                            Circle()
                                .stroke(isLatest ? AppTheme.background : AppTheme.accent, lineWidth: isLatest ? 2.5 : 2)
                        }
                        .position(point)
                }

                if let latestPoint {
                    LatestValueBadge(text: latestValueText)
                        .position(x: min(max(40, latestPoint.x), geometry.size.width - 40), y: 18)
                }

                HStack {
                    ForEach(trendData) { datum in
                        Text(datum.label)
                            .frame(maxWidth: .infinity)
                    }
                }
                .font(AppTypography.sans(10))
                .foregroundStyle(AppTheme.textDim)
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
            }
        }
    }

    private func grid(frame: CGRect) -> some View {
        VStack(spacing: frame.height / 3) {
            ForEach(0..<3, id: \.self) { _ in
                Rectangle()
                    .fill(AppTheme.divider.opacity(0.75))
                    .frame(height: 1)
            }
        }
        .frame(width: frame.width, height: frame.height, alignment: .top)
    }

    private func chartPoints(in frame: CGRect) -> [CGPoint] {
        guard !trendData.isEmpty else {
            return []
        }

        let values = trendData.map(\.value)
        let minValue = (values.min() ?? 0) - 1
        let maxValue = (values.max() ?? 0) + 1
        let span = max(maxValue - minValue, 1)

        return trendData.enumerated().map { index, datum in
            let xProgress = trendData.count == 1 ? 0.5 : Double(index) / Double(trendData.count - 1)
            let yProgress = (datum.value - minValue) / span
            return CGPoint(
                x: frame.minX + (frame.width * xProgress),
                y: frame.maxY - (frame.height * yProgress * 0.78) - frame.height * 0.08
            )
        }
    }

    private func linePath(points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)

            for index in points.indices.dropFirst() {
                let previous = points[index - 1]
                let current = points[index]
                let midpoint = (previous.x + current.x) / 2
                path.addCurve(
                    to: current,
                    control1: CGPoint(x: midpoint, y: previous.y),
                    control2: CGPoint(x: midpoint, y: current.y)
                )
            }
        }
    }

    private func areaPath(points: [CGPoint], frame: CGRect) -> Path {
        var path = linePath(points: points)
        guard let first = points.first, let last = points.last else {
            return path
        }

        path.addLine(to: CGPoint(x: last.x, y: frame.maxY))
        path.addLine(to: CGPoint(x: first.x, y: frame.maxY))
        path.closeSubpath()
        return path
    }
}

private struct LatestValueBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(AppTypography.sans(12, weight: .semibold))
            .foregroundStyle(AppTheme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(AppTheme.raisedBackground)
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AppTheme.accent.opacity(0.25), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct TrendDatum: Identifiable {
    let id: UUID
    let label: String
    let value: Double
    let isLatest: Bool

    init(id: UUID = UUID(), label: String, value: Double, isLatest: Bool) {
        self.id = id
        self.label = label
        self.value = value
        self.isLatest = isLatest
    }
}

private enum TrendWindow: String, CaseIterable, Identifiable {
    case day
    case week
    case month
    case quarter
    case year

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .day: return "1D"
        case .week: return "1W"
        case .month: return "1M"
        case .quarter: return "3M"
        case .year: return "1Y"
        }
    }

    var maxPoints: Int {
        switch self {
        case .day: return 4
        case .week: return 7
        case .month: return 6
        case .quarter: return 6
        case .year: return 6
        }
    }

    func contains(_ date: Date, relativeTo referenceDate: Date) -> Bool {
        let calendar = Calendar.current
        switch self {
        case .day:
            return date >= calendar.date(byAdding: .day, value: -1, to: referenceDate) ?? referenceDate
        case .week:
            return date >= calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate
        case .month:
            return date >= calendar.date(byAdding: .month, value: -1, to: referenceDate) ?? referenceDate
        case .quarter:
            return date >= calendar.date(byAdding: .month, value: -3, to: referenceDate) ?? referenceDate
        case .year:
            return date >= calendar.date(byAdding: .year, value: -1, to: referenceDate) ?? referenceDate
        }
    }

    func label(for date: Date) -> String {
        switch self {
        case .day:
            return date.formatted(.dateTime.hour(.defaultDigits(amPM: .abbreviated)))
        case .week:
            return date.formatted(.dateTime.weekday(.abbreviated))
        case .month:
            return date.formatted(.dateTime.month(.abbreviated).day())
        case .quarter:
            return date.formatted(.dateTime.month(.abbreviated).day())
        case .year:
            return date.formatted(.dateTime.month(.abbreviated))
        }
    }

    var sampleData: [TrendDatum] {
        switch self {
        case .day:
            return [
                TrendDatum(label: "7AM", value: 21, isLatest: false),
                TrendDatum(label: "11AM", value: 20, isLatest: false),
                TrendDatum(label: "3PM", value: 20, isLatest: false),
                TrendDatum(label: "Now", value: 19, isLatest: true)
            ]
        case .week:
            return [
                TrendDatum(label: "Thu", value: 21, isLatest: false),
                TrendDatum(label: "Sat", value: 20.5, isLatest: false),
                TrendDatum(label: "Mon", value: 20, isLatest: false),
                TrendDatum(label: "Wed", value: 19, isLatest: true)
            ]
        case .month:
            return [
                TrendDatum(label: "Jan 28", value: 21, isLatest: false),
                TrendDatum(label: "Feb 5", value: 20, isLatest: false),
                TrendDatum(label: "Feb 19", value: 20, isLatest: false),
                TrendDatum(label: "Mar 12", value: 19, isLatest: true)
            ]
        case .quarter:
            return [
                TrendDatum(label: "Jan 8", value: 23, isLatest: false),
                TrendDatum(label: "Jan 28", value: 21.5, isLatest: false),
                TrendDatum(label: "Feb 19", value: 20.5, isLatest: false),
                TrendDatum(label: "Mar 12", value: 19, isLatest: true)
            ]
        case .year:
            return [
                TrendDatum(label: "Oct", value: 23, isLatest: false),
                TrendDatum(label: "Dec", value: 22, isLatest: false),
                TrendDatum(label: "Jan", value: 21, isLatest: false),
                TrendDatum(label: "Mar", value: 19, isLatest: true)
            ]
        }
    }
}

private struct TrendWindowButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(11, weight: .semibold))
            .foregroundStyle(isSelected ? AppTheme.primaryButtonText : AppTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? AppTheme.accent : AppTheme.raisedBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(isSelected ? AppTheme.accent : AppTheme.divider, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.18), value: configuration.isPressed)
    }
}

private struct HomeMassBreakdown {
    let leanMassText: String
    let fatMassText: String

    static let sample = HomeMassBreakdown(
        leanMassText: "144 lb",
        fatMassText: "34 lb"
    )
}
