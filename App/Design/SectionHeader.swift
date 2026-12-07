import SwiftUI

/// A section heading in Nunito Bold (`hhTitle3`), black in light mode and white in dark mode.
struct SectionHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.hhTitle3)
            .foregroundStyle(.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The short gold rule under large titles on tab roots, the Home header and About. Never under a grade.
struct TitleRule: View {
    var body: some View {
        Capsule()
            .fill(.gold)
            .frame(width: Design.Size.titleRule.width, height: Design.Size.titleRule.height)
            .accessibilityHidden(true)
    }
}
