import SwiftUI

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(16, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.accent.opacity(configuration.isPressed ? 0.9 : 1))
            .foregroundStyle(AppTheme.primaryButtonText)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: AppTheme.accentDim.opacity(configuration.isPressed ? 0.2 : 0.45), radius: 14, y: 8)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTypography.sans(15, weight: .medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.secondaryBackground.opacity(configuration.isPressed ? 0.98 : 1))
            .foregroundStyle(configuration.isPressed ? AppTheme.textPrimary : AppTheme.textSecondary)
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(AppTheme.heroEdge.opacity(configuration.isPressed ? 0.7 : 1), lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
