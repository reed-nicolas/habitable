import SwiftUI

/// S11 What happens to your report. Never promises anonymity.
struct PrivacyView: View {
    var body: some View {
        List {
            Section {
                Text("Published entries show the problem and month, not your name.")
                    .font(.hhBody)
            }
            Section {
                ForEach(Array(ReportSteps.all.enumerated()), id: \.offset) { index, step in
                    NumberedStep(number: index + 1, text: step)
                }
                Text("If the problem isn't fixed, the app helps you prepare a City inspection request.")
            } header: {
                SectionHeader("What happens next")
            }
            Section {
                Text("The building's history shows the problem type, month, status, and any owner reply. Your name, unit, description, and photos are never published.")
                Text("In buildings with fewer than 8 units, reports show grouped by season and type, and a lone report is held until a second one arrives.")
                Text("Moderators see your full report, including your name, so they can follow up.")
                Text("Owners can reply with dated facts. Disputed entries stay out of building pages and counts until they're reviewed.")
                Text("“Resolved” means the tenant confirmed the repair or a City record verified the correction, not just the owner's word. Students never mark a report fixed.")
            } header: {
                SectionHeader("What's published")
            }
            Section {
                Text("Letters you write stay in this app until you copy or share them. Anything you share may be kept by the app or person you share it with. You can delete your copies of reports and letters from My Reports.")
            } header: {
                SectionHeader("Your copies")
            }
            Section {
                Text("California law prohibits certain retaliation for good-faith repair complaints. The protections depend on the facts. If your landlord raises your rent, cuts services, or threatens eviction after you report a problem, contact a Rent Board counselor.")
                RentBoardCallLink(id: "privacy.rentBoardCall")
                Text("This app isn't legal advice.")
            } header: {
                SectionHeader("Your rights")
            }
        }
        .font(.hhSubheadline)
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .readableColumn()
        .accessibilityIdentifier("privacy.list")
        .navigationTitle("What happens to your report")
        .navigationBarTitleDisplayMode(.inline)
    }
}
