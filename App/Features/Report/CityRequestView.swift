import SwiftUI

/// S24 City inspection request: a ready summary to copy, then the City's form, page, email, or phone. The app sends nothing.
struct CityRequestView: View {
    let details: IssueDetails
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow: ReportFlow?
    @State private var streetNumber = ""

    private static let formURL = URL(string: "https://berkeleyca.gov/sites/default/files/2022-02/Request-for-Service-Housing-Inspection.pdf")!
    private static let formEmail = "hce@berkeleyca.gov"

    var body: some View {
        let summary = CityRequestSummary.text(for: details, streetNumber: streetNumber, catalog: model.catalog)
        let office = model.catalog.resource("housing-code-inspections")
        let needsStreetNumber = if case .catalog = details.building { streetNumber.trimmingCharacters(in: .whitespaces).isEmpty } else { false }
        List {
            Section {
                Text("You can ask the City for a housing inspection. The City's request form asks you to certify that you told your landlord about the problem first, and when and how. If it isn't safe to tell your landlord, call the City before you send the form. If the City finds a violation, it issues a notice with a correction date. The City schedules a visit, and the owner should be present. The first inspection is free.")
                    .font(.hhBody)
                    .foregroundStyle(.ink)
                    .listRowBackground(Color.clear)
            }

            Section {
                if case .catalog = details.building {
                    LabeledContent("Street number") {
                        TextField("Street number", text: $streetNumber, prompt: Text("Required"))
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("cityRequest.streetNumber")
                    }
                }
                VStack(spacing: Design.Space.s) {
                    Text(summary)
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                        .textSelection(.enabled)
                        .padding(Design.Space.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.subtleFill, in: .rect(cornerRadius: Design.Radius.thumb))
                        .accessibilityIdentifier("cityRequest.summary")
                    CopyButton { summary }
                        .disabled(needsStreetNumber)
                        .accessibilityIdentifier("cityRequest.copy")
                }
                .padding(.vertical, Design.Space.xs)
            } header: {
                SectionHeader("Your request")
            }

            Section {
                Link(destination: Self.formURL) {
                    ActionLabel("Open the City's request form (PDF)", systemImage: "doc.text")
                        .font(.hhHeadline)
                }
                .accessibilityIdentifier("cityRequest.openForm")
                if let email = URL(string: "mailto:\(Self.formEmail)") {
                    Link(destination: email) {
                        DetailActionLabel("Email the form", detail: Self.formEmail, systemImage: "envelope")
                            .font(.hhHeadline)
                    }
                    .accessibilityIdentifier("cityRequest.email")
                }
                if let website = office?.website {
                    Link(destination: website.url) {
                        ActionLabel("Open the City's request page", systemImage: "arrow.up.right.square")
                            .font(.hhHeadline)
                    }
                    .accessibilityIdentifier("cityRequest.openPage")
                }
                if let phone = office?.phones.first {
                    PhoneLink(phone: phone)
                        .font(.hhHeadline)
                        .accessibilityIdentifier("cityRequest.call")
                }
            } header: {
                SectionHeader("Send it to the City")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("City inspection request")
        .navigationBarTitleDisplayMode(.inline)
        .frame(maxWidth: Design.Size.readingWidth)
        .frame(maxWidth: .infinity)
        .background(.groupedBackground)
        .accessibilityIdentifier("cityRequest.list")
        .toolbar {
            // After the report is sent there's nothing left to save; before, Done asks before discarding the draft.
            if let flow {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") {
                        if flow.sentReportID == nil { flow.cancel(model: model) } else { model.activeSheet = nil }
                    }
                        .accessibilityIdentifier("cityRequest.done")
                }
            }
        }
    }
}
