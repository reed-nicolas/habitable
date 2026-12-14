import SwiftUI

/// The four steps after a report is sent, shown on R4 and S11 so both say the same thing.
enum ReportSteps {
    static let all = [
        "Housing Commission moderators check that the report is complete and that you live at the address. They don't verify the problem.",
        "Each month, reviewed reports are added to the building's history. Entries show the problem and month, not your name.",
        "The Commission follows up with tenants to confirm the fix.",
        "When reports pile up, the Commission sends its inspector back for a new full inspection.",
    ]
}

/// A numbered step with its number in an accent circle (style guide 9), in a list row or a card.
struct NumberedStep: View {
    let number: Int
    let text: String
    @ScaledMetric(relativeTo: .subheadline) private var circleSize = 24

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Design.Space.s) {
            Text("\(number)")
                .font(.hhFootnote.weight(.semibold))
                .foregroundStyle(.onButton)
                .frame(width: circleSize, height: circleSize)
                .background(.accent, in: .circle)
                .accessibilityLabel("Step \(number)")
            Text(text)
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}
