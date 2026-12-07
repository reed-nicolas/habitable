import SwiftUI

/// "Call the Rent Board, 510-981-7368", from the catalog's Rent Board resource.
struct RentBoardCallLink: View {
    @Environment(AppModel.self) private var model
    let id: String

    var body: some View {
        if let phone = model.catalog.resource("rent-board")?.phones.first {
            PhoneLink(phone: phone)
                .font(.hhSubheadline)
                .accessibilityIdentifier(id)
        }
    }
}
