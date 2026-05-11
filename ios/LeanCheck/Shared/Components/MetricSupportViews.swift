import SwiftUI

struct ConfidenceMeter: View {
    let level: ConfidenceLevel
    var showsLabel = true

    private var fillWidth: CGFloat {
        switch level {
        case .low:
            return 0.34
        case .medium:
            return 0.64
        case .high:
            return 0.9
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(AppTheme.divider.opacity(0.8))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.accent, AppTheme.accentHighlight],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geometry.size.width * fillWidth)
                }
            }
            .frame(height: 6)

            if showsLabel {
                Text("\(level.title) confidence")
                    .font(AppTypography.sans(12, weight: .medium))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
    }
}

struct DeltaPill: View {
    enum Tone {
        case positive
        case neutral
        case warning

        var foreground: Color {
            switch self {
            case .positive, .neutral:
                return AppTheme.quietTint
            case .warning:
                return AppTheme.warningTint
            }
        }

        var background: Color {
            switch self {
            case .positive, .neutral:
                return AppTheme.successBackground
            case .warning:
                return AppTheme.warningBackground
            }
        }
    }

    let text: String
    var tone: Tone = .positive

    var body: some View {
        Text(text)
            .font(AppTypography.sans(12, weight: .semibold))
            .foregroundStyle(tone.foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(tone.background)
            .clipShape(Capsule())
    }
}

struct MetricStatCard: View {
    let label: String
    let value: String
    let detail: String?
    var valueColor: Color = AppTheme.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(AppTypography.sans(11, weight: .semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(AppTheme.textSecondary)

            Text(value)
                .font(AppTypography.display(28, weight: .medium))
                .foregroundStyle(valueColor)

            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(AppTypography.sans(12))
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .surfaceCard()
    }
}

struct PrivacyFactRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 28, height: 28)
                .background(AppTheme.secondaryBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTypography.sans(14, weight: .semibold))
                    .foregroundStyle(AppTheme.textPrimary)

                Text(detail)
                    .font(AppTypography.sans(13))
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer(minLength: 0)
        }
        .surfaceCard()
    }
}
