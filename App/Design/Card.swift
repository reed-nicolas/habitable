import SwiftUI

extension View {
    /// A content card on the grouped background (style guide 4).
    func card(padding: CGFloat = Design.Space.m) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.surface, in: .rect(cornerRadius: Design.Radius.card))
    }
}
