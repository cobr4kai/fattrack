import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.051, green: 0.043, blue: 0.035)
    static let secondaryBackground = Color(red: 0.11, green: 0.09, blue: 0.063)
    static let tertiaryBackground = Color(red: 0.137, green: 0.11, blue: 0.075)
    static let panelBackground = Color(red: 0.11, green: 0.09, blue: 0.063)
    static let raisedBackground = Color(red: 0.137, green: 0.11, blue: 0.075)
    static let textPrimary = Color(red: 0.929, green: 0.898, blue: 0.835)
    static let textSecondary = Color(red: 0.478, green: 0.435, blue: 0.388)
    static let textDim = Color(red: 0.29, green: 0.251, blue: 0.22)
    static let divider = Color.white.opacity(0.07)
    static let accent = Color(red: 0.788, green: 0.663, blue: 0.431)
    static let accentDim = Color(red: 0.788, green: 0.663, blue: 0.431).opacity(0.14)
    static let quietTint = Color(red: 0.427, green: 0.749, blue: 0.58)
    static let warningTint = Color(red: 0.831, green: 0.569, blue: 0.353)
    static let warningBackground = Color(red: 0.831, green: 0.569, blue: 0.353).opacity(0.12)
    static let successBackground = Color(red: 0.427, green: 0.749, blue: 0.58).opacity(0.12)
    static let heroBackground = Color(red: 0.11, green: 0.09, blue: 0.063)
    static let heroEdge = Color.white.opacity(0.08)
    static let sunTint = Color(red: 0.788, green: 0.663, blue: 0.431).opacity(0.18)
    static let shadow = Color.black.opacity(0.32)
}

enum AppTypography {
    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

struct SurfaceCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(AppTheme.panelBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(AppTheme.heroEdge, lineWidth: 1)
            }
            .shadow(color: AppTheme.shadow, radius: 20, y: 12)
    }
}

struct HeroPanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 22)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(AppTheme.heroBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(AppTheme.heroEdge, lineWidth: 1)
            }
            .shadow(color: AppTheme.shadow, radius: 22, y: 12)
    }
}

struct FormPanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(AppTheme.raisedBackground)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(AppTheme.heroEdge, lineWidth: 1)
            }
    }
}

struct EditorialSectionModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.vertical, 10)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(AppTheme.divider)
                    .frame(height: 1)
            }
    }
}

extension View {
    func surfaceCard() -> some View {
        modifier(SurfaceCardModifier())
    }

    func heroPanel() -> some View {
        modifier(HeroPanelModifier())
    }

    func formPanel() -> some View {
        modifier(FormPanelModifier())
    }

    func editorialSection() -> some View {
        modifier(EditorialSectionModifier())
    }
}
