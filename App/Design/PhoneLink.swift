import SwiftUI

/// A `tel:` link labelled "Call the Rent Board, 510-981-7368", for any catalog phone. iOS confirms the call, so there's no dialog.
struct PhoneLink: View {
    let phone: Resource.Phone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if let url = URL(string: "tel:\(phone.number)") {
            Link(destination: url) {
                // "Call 911" already says the number.
                if phone.label.hasSuffix(phone.display) {
                    ActionLabel(phone.label, systemImage: "phone")
                } else if dynamicTypeSize.isAccessibilitySize {
                    DetailActionLabel(phone.label, detail: phone.display, systemImage: "phone")
                } else {
                    ActionLabel("\(phone.label), \(phone.display)", systemImage: "phone")
                }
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

/// An action label with a detail line, such as an email address or phone number, that shrinks to stay on one line.
struct DetailActionLabel: View {
    let title: String
    let detail: String
    let systemImage: String
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(_ title: String, detail: String, systemImage: String) {
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
    }

    var body: some View {
        Group {
            // A list row's label lays out its title so a one-line text truncates instead of shrinking, so at the largest sizes the detail sits below the label.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Label { Text(title).multilineTextAlignment(.leading) } icon: { Image(systemName: systemImage) }
                    detailText
                }
            } else {
                Label {
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text(title)
                        detailText
                    }
                } icon: {
                    Image(systemName: systemImage)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: Design.Size.minHit, alignment: .leading)
        .contentShape(.rect)
    }

    private var detailText: some View {
        Text(detail).lineLimit(1).minimumScaleFactor(0.5)
    }
}
