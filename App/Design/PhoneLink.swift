import SwiftUI

/// A `tel:` link labelled "Call the Rent Board, 510-981-7368", for any catalog phone. iOS confirms the call, so there's no dialog.
struct PhoneLink: View {
    let phone: Resource.Phone

    /// "Call 911" already says the number.
    private var title: String {
        phone.label.hasSuffix(phone.display) ? phone.label : "\(phone.label), \(phone.display)"
    }

    var body: some View {
        if let url = URL(string: "tel:\(phone.number)") {
            Link(destination: url) {
                ActionLabel(title, systemImage: "phone")
            }
        }
    }
}

/// A link label whose wrapped lines stay leading-aligned, with a 44 pt tap area across its row.
struct ActionLabel: View {
    let title: String
    let systemImage: String

    init(_ title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        Label {
            Text(title).multilineTextAlignment(.leading)
        } icon: {
            Image(systemName: systemImage)
        }
        .frame(maxWidth: .infinity, minHeight: Design.Size.minHit, alignment: .leading)
        .contentShape(.rect)
    }
}
