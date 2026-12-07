import SwiftUI

/// S24 City inspection request: a ready summary to copy, then the City's page or phone. The app sends nothing.
struct CityRequestView: View {
    let reportID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let report = model.report(reportID) {
            content(report)
        } else {
            ContentUnavailableView("Report not found", systemImage: "doc.text")
        }
    }

    private func content(_ report: Report) -> some View {
        let summary = CityRequestSummary.text(for: report.details, catalog: model.catalog)
        let office = model.catalog.resource("housing-code-inspections")
        return List {
            Section {
                Text("You can ask the City for a housing inspection. The City suggests telling your landlord first, and its request form asks when you did. If the City finds a violation, it issues a notice with a correction date. The City schedules a visit, and the owner should be present. The first inspection is free. If the City's online portal doesn't open, email its request form to hce@berkeleyca.gov or call.")
                    .font(.hhBody)
                    .foregroundStyle(.ink)
                    .listRowBackground(Color.clear)
            }

            Section {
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
                        .accessibilityIdentifier("cityRequest.copy")
                }
                .padding(.vertical, Design.Space.xs)
            } header: {
                SectionHeader("Your request")
            } footer: {
                if case .catalog = report.details.building {
                    Text("Add your street number. Addresses in this app show only the street.")
                        .foregroundStyle(.inkSecondary)
                }
            }

            Section {
                if let website = office?.website {
                    Link(destination: website.url) {
                        Label("Open the City's request page", systemImage: "arrow.up.right.square")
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
            } footer: {
                Text("This app doesn't contact the City for you.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("City inspection request")
        .navigationBarTitleDisplayMode(.inline)
        .frame(maxWidth: Design.Size.readingWidth)
        .frame(maxWidth: .infinity)
        .background(.groupedBackground)
        .accessibilityIdentifier("cityRequest.list")
    }
}
