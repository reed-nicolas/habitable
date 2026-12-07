import SwiftUI
import UIKit

extension View {
    /// Data spec 7.14: shown when no mail app could open a prefilled email.
    func mailFallbackAlert(isPresented: Binding<Bool>, address: String) -> some View {
        alert("No mail app is set up", isPresented: isPresented) {
            Button("Copy address") { UIPasteboard.general.string = address }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(address)
        }
    }
}
