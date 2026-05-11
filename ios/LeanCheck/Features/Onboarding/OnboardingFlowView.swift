import SwiftUI

struct OnboardingFlowView: View {
    @State private var page = 0

    let onComplete: () -> Void

    var body: some View {
        TabView(selection: $page) {
            welcomePage
                .tag(0)

            guidePage
                .tag(1)
        }
        .tabViewStyle(.page(indexDisplayMode: .always))
        .background(AppTheme.background.ignoresSafeArea())
    }

    private var welcomePage: some View {
        ZStack {
            WelcomeParticleHero()
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 24) {
                Spacer()

                (
                    Text("See body composition\ntrends powered by\n")
                        .foregroundStyle(AppTheme.textPrimary)
                    +
                    Text("state-of-the-art AI")
                        .italic()
                        .foregroundStyle(AppTheme.accent)
                )
                .font(AppTypography.display(42, weight: .medium))
                .lineSpacing(2)

                Button("Start First Check-In ->") {
                    onComplete()
                }
                .buttonStyle(WelcomeCTAButtonStyle())
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 44)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }

    private var guidePage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How it works")
                    .font(AppTypography.display(30, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)

                GuideRow(title: "Basic details first", detail: "Height, weight, and sex keep the estimate grounded.")
                GuideRow(title: "Three clear photos", detail: "Front, side, and back with the same setup each time.")
                GuideRow(title: "Trend over time", detail: "Use monthly check-ins to compare direction, not perfection.")

                Text("Wellness tracking only. Not for diagnosis, treatment, or medical decisions.")
                    .font(AppTypography.sans(12))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.top, 4)

                Button("Start First Check-In") {
                    onComplete()
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 8)
            }
            .padding(24)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }
}

private struct GuideRow: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(AppTypography.sans(14, weight: .semibold))
                .foregroundStyle(AppTheme.textPrimary)
            Text(detail)
                .font(AppTypography.sans(13))
                .foregroundStyle(AppTheme.textSecondary)
        }
        .surfaceCard()
    }
}

private struct WelcomeParticleHero: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            Canvas { context, size in
                let colors = particleColors
                context.addFilter(.blur(radius: 18))

                for index in 0..<46 {
                    let seed = Double(index) * 0.137
                    let x = size.width * CGFloat((sin(time * 0.12 + seed * 2.8) + 1) * 0.5)
                    let y = size.height * CGFloat((cos(time * 0.09 + seed * 3.2) + 1) * 0.5)
                    let radius = CGFloat(18 + (index % 4) * 10)
                    let color = colors[index % colors.count]

                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: radius, height: radius)),
                        with: .color(color.opacity(particleOpacity))
                    )
                }
            }
            .background(
                LinearGradient(
                    colors: [
                        AppTheme.background,
                        AppTheme.heroBackdropBottom
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }

    private var particleColors: [Color] {
        switch colorScheme {
        case .light:
            return [AppTheme.accentHighlight, AppTheme.accent, AppTheme.warningTint]
        default:
            return [AppTheme.accent, AppTheme.textPrimary.opacity(0.85), AppTheme.quietTint]
        }
    }

    private var particleOpacity: Double {
        switch colorScheme {
        case .light:
            return 0.11
        default:
            return 0.08
        }
    }
}

private struct WelcomeCTAButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.accentDim.opacity(configuration.isPressed ? 0.22 : 0.14))
            .foregroundStyle(AppTheme.accent)
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.accent.opacity(0.35), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
