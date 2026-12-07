import SwiftUI

/// The one prominent button on a screen: Berkeley Blue in light mode, gold with Blue Dark text in dark mode.
struct PrimaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    init(_ title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Group {
                if let systemImage, !typeSize.isAccessibilitySize {
                    Label(title, systemImage: systemImage)
                } else {
                    Text(title).multilineTextAlignment(.center)
                }
            }
            .font(.hhHeadline)
            .foregroundStyle(.onButton)
            .frame(maxWidth: .infinity, minHeight: Design.Size.prominentButtonHeight)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(.buttonFill)
    }
}
