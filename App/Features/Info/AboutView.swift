import SwiftUI

/// S10 About and contact. Its lead is the app's only disclosure that the data is illustrative.
struct AboutView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List {
            Section {
                ScreenHeader(title: "About and contact") {
                    if model.catalog.isSample {
                        Text("Buildings, grades, rents, and reports in this version are illustrative, made for a class project.")
                            .accessibilityIdentifier("about.disclosure")
                    }
                }
                .listRowBackground(Color.clear)
            }
            Section {
                Text("In a survey of households in registered Berkeley rent-stabilized units conducted October 2022 through April 2023, 79% reported at least one problem in their building, 28% reported mold or mildew, and 26% reported a heating problem. Students may be underrepresented. Among households that moved in from 2013 through 2022, 74% of full-time-student households expected to move within one or two years, compared with 44% of other households. In the same group, 30% of full-time-student households knew their unit was rent-controlled, compared with 55% of other households. What one tenant learns often leaves with them. This app keeps it with the building.")
                    .font(.hhSubheadline)
            } header: {
                SectionHeader("Why this exists")
            }
            Section {
                ForEach(AboutTopic.all) { topic in
                    DisclosureGroup {
                        Text(topic.text)
                            .font(.hhSubheadline)
                    } label: {
                        Text(topic.title)
                            .font(.hhHeadline)
                    }
                }
            }
            CreditsSection()
            Section {
                AboutLink("How this works", systemImage: "questionmark.circle", route: .ratings(section: nil), id: "about.howItWorks")
                AboutLink("What happens to your report", systemImage: "lock", route: .privacy, id: "about.privacy")
                AboutLink("Who to contact", systemImage: "phone", route: .resources, id: "about.resources")
                AboutLink("For landlords", systemImage: "building.2", route: .landlords(buildingID: nil), id: "about.landlords")
            } header: {
                SectionHeader("More")
            }
            ContactSection()
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .readableColumn()
        .accessibilityIdentifier("about.list")
        .contentTitle("About and contact")
    }
}

private struct AboutTopic: Identifiable {
    let title: String
    let text: String
    var id: String { title }

    static let all = [
        AboutTopic(title: "Why it's a climate issue", text: "Buildings caused 39% of Berkeley's greenhouse gas emissions in 2023, mostly from natural gas. Sealing drafts can reduce heating demand. Leaky buildings let in wildfire smoke, and homes without effective cooling can overheat in heat waves. Each building page shows its smoke and heat readiness."),
        AboutTopic(title: "Who would run it", text: "Proposed operator: the ASUC Housing Commission, a student body that acts independently of the University. Proposed partners: the Berkeley Rent Board, City Housing Code Inspections, the Basic Needs Center, and University Health Services. No partnership is confirmed."),
        AboutTopic(title: "Where grades come from", text: "Housing Commission inspectors grade buildings with one published checklist, in selected units and common areas. They enter a unit only with its tenant's permission, and common areas only with the owner's. An owner can also ask for this inspection. City inspection records, obtained through public records requests, show beside the grade as official code findings and never set it. Owner self-inspection checklists are labeled as such and never count. A full grade needs observed evidence for at least 80% of applicable weighted checks, all applicable critical checks, a declared unit and common-area scope, and an inspection from the past 18 months. Without common-area access, a record stays partial."),
        AboutTopic(title: "How it pushes for better housing", text: "Tenants tell their landlord first and report problems that don't get fixed. Housing Commission moderators check each report and add it to the building's history each month, without the student's name, and owners can reply. The Commission follows up to confirm fixes and asks for a reinspection when reports pile up. For a problem that stays unfixed, the app prepares a City inspection request; the City may inspect and, if it finds a violation, issue a notice. The Commission brings aggregated counts to the City and the Rent Board."),
        AboutTopic(title: "Limits", text: "Grades reflect what was inspected and when. Reports are tenants' accounts until verified. This app isn't legal advice."),
    ]
}

private struct CreditsSection: View {
    private let members = ["Ryan Alavi", "Joyce Kwon", "Yewon Lee", "Sam Moujaes", "Nicolas Reed"]
    private let instructors = ["Lauren van der Walt, PhD, MPH, MA", "Marlon Maus, MD, DrPH, FACS"]

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text("PH 101 · Fall 2026 · Section 102 · Group 6")
                    .font(.hhHeadline)
                    .padding(.bottom, Design.Space.xxs)
                ForEach(members, id: \.self) { Text($0) }
            }
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                CreditLabel("Instructors")
                ForEach(instructors, id: \.self) { Text($0) }
                CreditLabel("Teaching assistant, Section 102")
                    .padding(.top, Design.Space.xs)
                Text("Joey Uzarski")
            }
        } header: {
            SectionHeader("Made by")
        }
        .font(.hhBody)
        .accessibilityIdentifier("about.credits")
    }
}

private struct CreditLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.hhFootnote)
            .foregroundStyle(.inkSecondary)
    }
}

private struct AboutLink: View {
    let title: String
    let systemImage: String
    let route: AppRoute
    let id: String

    init(_ title: String, systemImage: String, route: AppRoute, id: String) {
        self.title = title
        self.systemImage = systemImage
        self.route = route
        self.id = id
    }

    var body: some View {
        NavigationLink(value: route) {
            Label {
                Text(title).foregroundStyle(.ink)
            } icon: {
                Image(systemName: systemImage).foregroundStyle(.accent)
            }
        }
        .accessibilityIdentifier(id)
    }
}

private struct ContactSection: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var showsMailFallback = false

    var body: some View {
        let contact = model.catalog.contact
        Section {
            mailButton("Ask about a grade", requestID: "question", id: "about.contact.question")
            mailButton("Report a mistake in a record", requestID: "recordCorrection", id: "about.contact.correction")
            Menu {
                Button("Request an inspection") { open("inspectionRequest") }
                Button("Respond to a student report") { open("ownerResponse") }
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text("For landlords").foregroundStyle(.ink)
                        Text("Request an inspection or respond to a report")
                            .font(.hhFootnote)
                            .foregroundStyle(.inkSecondary)
                    }
                } icon: {
                    Image(systemName: "envelope").foregroundStyle(.accent)
                }
            }
            .accessibilityIdentifier("about.contact.landlords")
        } header: {
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                SectionHeader("Contact")
                Text("Emails open in your mail app with a subject and a few questions filled in.")
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
            }
            .textCase(nil)
        }
        .mailFallbackAlert(isPresented: $showsMailFallback, address: contact.email)
    }

    private func mailButton(_ title: String, requestID: String, id: String) -> some View {
        Button { open(requestID) } label: {
            Label {
                Text(title).foregroundStyle(.ink)
            } icon: {
                Image(systemName: "envelope").foregroundStyle(.accent)
            }
        }
        .accessibilityIdentifier(id)
    }

    private func open(_ requestID: String) {
        guard let url = model.catalog.contact.mailURL(for: requestID) else { return }
        openURL(url) { accepted in
            if !accepted { showsMailFallback = true }
        }
    }
}
