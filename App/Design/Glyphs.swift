import SwiftUI

/// The red octagon that marks a critical finding.
struct CriticalGlyph: View {
    var body: some View {
        Image(systemName: "exclamationmark.octagon.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(.onGrade, .statusCritical)
    }
}

/// The trailing arrow on a row that opens another screen.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.hhFootnote.weight(.semibold))
            .foregroundStyle(.inkTertiary)
            .accessibilityHidden(true)
    }
}

/// Keeps a glyph close to its text instead of the wider list icon column.
struct TightLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Design.Space.xxs) {
            configuration.icon.accessibilityHidden(true)
            configuration.title
        }
    }
}

extension LabelStyle where Self == TightLabelStyle {
    static var tight: TightLabelStyle { TightLabelStyle() }
}
