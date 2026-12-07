import SwiftUI

/// A list row's leading icon at a fixed, scaled width, so row text lines up whatever the symbol.
struct RowIcon: View {
    let systemImage: String
    @ScaledMetric(relativeTo: .body) private var width = 28

    var body: some View {
        Image(systemName: systemImage)
            .foregroundStyle(.accent)
            .frame(width: width)
    }
}
