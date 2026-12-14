import SwiftUI

/// S22 For landlords. `buildingID` only goes into the email subject; the screen never shows a building.
struct LandlordsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    let buildingID: String?

    var body: some View {
        List {
            Section {
                ScreenHeader(title: "For landlords") {
                    Text("Here's how to get a building inspected, reply to a student report, and ask the Commission to reinspect after a fix.")
                }
                .listRowBackground(Color.clear)
            }
            LandlordTopic("Grades are public", "Each building's grade, findings, and inspection history are public. Grades come only from Housing Commission inspections, including those that owners request. City inspection findings show beside the grade. Student reports never change a grade.")
            LandlordTopic("Request a Commission inspection", "An inspector hired by the Housing Commission uses the app's published checklist. Inspectors enter a unit only with its tenant's permission, and common areas only with yours. Without common-area access, the record stays partial. The results are published whatever they show, and a new grade replaces the old one right away. A grade describes conditions on the inspection date. It isn't a certification.")
            LandlordTopic("Reply to a student report", "Send the report's category and month with one or two dated facts, such as “Heater replaced Nov 18.” Your reply appears under the report with its date. A report counts as resolved only when the tenant confirms the repair or a City record verifies the correction.", note: "Use “Respond to a student report” under Contact in About and contact.")
            LandlordTopic("After a fix", "A verified fix shows beside the grade. The grade itself changes only at the next full inspection. To ask for one, request a Commission inspection and say what was fixed and when.")
            Section {
                PrimaryButton("Request a Commission inspection", systemImage: "envelope", action: requestInspection)
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("landlords.requestInspection")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .readableColumn()
        .accessibilityIdentifier("landlords.list")
        .contentTitle("For landlords")
    }

    private func requestInspection() {
        let building = buildingID.flatMap(model.catalog.building)
        guard let url = model.catalog.contact.mailURL(for: "inspectionRequest", building: building) else { return }
        openURL(url)
    }
}

private struct LandlordTopic: View {
    let title: String
    let text: String
    var note: String?

    init(_ title: String, _ text: String, note: String? = nil) {
        self.title = title
        self.text = text
        self.note = note
    }

    var body: some View {
        Section {
            Text(text)
            if let note {
                Text(note).foregroundStyle(.inkSecondary)
            }
        } header: {
            SectionHeader(title)
        }
        .font(.hhSubheadline)
    }
}
