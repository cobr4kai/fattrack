import SwiftUI

struct AnalysisLoadingView: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            ProgressView()
                .controlSize(.large)
                .tint(AppTheme.accent)

            VStack(spacing: 10) {
                Text("Building your estimate")
                    .font(AppTypography.display(28, weight: .medium))
                    .foregroundStyle(AppTheme.textPrimary)

                Text("LeanCheck is reviewing your photos and inputs to return a wellness-focused estimate.")
                    .multilineTextAlignment(.center)
                    .font(AppTypography.sans(14))
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.horizontal, 24)
            }

            Spacer()

            Text("No medical claims. No exact percentage. Just a private trend check.")
                .font(AppTypography.sans(12))
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background.ignoresSafeArea())
    }
}
