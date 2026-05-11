import SwiftUI
import UIKit

enum AppTheme {
    static let background = dynamicColor(
        light: color(0.980, 0.961, 0.929),
        dark: color(0.051, 0.043, 0.035)
    )
    static let secondaryBackground = dynamicColor(
        light: color(0.957, 0.929, 0.878),
        dark: color(0.110, 0.090, 0.063)
    )
    static let tertiaryBackground = dynamicColor(
        light: color(0.937, 0.898, 0.831),
        dark: color(0.137, 0.110, 0.075)
    )
    static let panelBackground = dynamicColor(
        light: color(1.000, 1.000, 1.000),
        dark: color(0.110, 0.090, 0.063)
    )
    static let raisedBackground = dynamicColor(
        light: color(0.937, 0.898, 0.831),
        dark: color(0.137, 0.110, 0.075)
    )

    static let textPrimary = dynamicColor(
        light: color(0.110, 0.078, 0.043),
        dark: color(0.929, 0.898, 0.835)
    )
    static let textSecondary = dynamicColor(
        light: color(0.420, 0.357, 0.282),
        dark: color(0.478, 0.435, 0.388)
    )
    static let textDim = dynamicColor(
        light: color(0.690, 0.596, 0.502),
        dark: color(0.290, 0.251, 0.220)
    )

    static let divider = dynamicColor(
        light: color(0.000, 0.000, 0.000, alpha: 0.09),
        dark: color(1.000, 1.000, 1.000, alpha: 0.07)
    )
    static let accent = dynamicColor(
        light: color(0.620, 0.435, 0.173),
        dark: color(0.788, 0.663, 0.431)
    )
    static let accentDim = dynamicColor(
        light: color(0.620, 0.435, 0.173, alpha: 0.12),
        dark: color(0.788, 0.663, 0.431, alpha: 0.14)
    )
    static let accentHighlight = dynamicColor(
        light: color(0.773, 0.612, 0.341),
        dark: color(0.910, 0.790, 0.540)
    )
    static let primaryButtonText = dynamicColor(
        light: color(0.110, 0.078, 0.043),
        dark: color(0.051, 0.043, 0.035)
    )

    static let quietTint = dynamicColor(
        light: color(0.122, 0.478, 0.322),
        dark: color(0.427, 0.749, 0.580)
    )
    static let warningTint = dynamicColor(
        light: color(0.722, 0.384, 0.157),
        dark: color(0.831, 0.569, 0.353)
    )
    static let warningBackground = dynamicColor(
        light: color(0.722, 0.384, 0.157, alpha: 0.10),
        dark: color(0.831, 0.569, 0.353, alpha: 0.12)
    )
    static let successBackground = dynamicColor(
        light: color(0.122, 0.478, 0.322, alpha: 0.10),
        dark: color(0.427, 0.749, 0.580, alpha: 0.12)
    )

    static let heroBackground = dynamicColor(
        light: color(1.000, 1.000, 1.000),
        dark: color(0.110, 0.090, 0.063)
    )
    static let heroEdge = dynamicColor(
        light: color(0.000, 0.000, 0.000, alpha: 0.08),
        dark: color(1.000, 1.000, 1.000, alpha: 0.08)
    )
    static let heroBackdropBottom = dynamicColor(
        light: color(0.941, 0.910, 0.847),
        dark: color(0.070, 0.055, 0.040)
    )
    static let sunTint = dynamicColor(
        light: color(0.620, 0.435, 0.173, alpha: 0.12),
        dark: color(0.788, 0.663, 0.431, alpha: 0.18)
    )
    static let shadow = dynamicColor(
        light: color(0.000, 0.000, 0.000, alpha: 0.12),
        dark: color(0.000, 0.000, 0.000, alpha: 0.32)
    )

    private static func dynamicColor(light: UIColor, dark: UIColor) -> Color {
        Color(
            uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark ? dark : light
            }
        )
    }

    private static func color(_ red: Double, _ green: Double, _ blue: Double, alpha: Double = 1.0) -> UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }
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
