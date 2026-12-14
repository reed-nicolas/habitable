import SwiftUI
import os

/// S19 Report detail, read-only.
struct ReportDetailView: View {
    let reportID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let report = model.report(reportID), let problem = model.catalog.problem(report.details.problemId) {
            ReportDetailList(report: report, problem: problem)
        } else {
            ContentUnavailableView("Report not found", systemImage: "doc.text")
        }
    }
}

private struct ReportDetailList: View {
    let report: Report
    let problem: ReportProblem
    @Environment(AppModel.self) private var model
    @State private var isConfirmingDelete = false
    @State private var isShowingLetterError = false

    var body: some View {
        let details = report.details
        let catalog = model.catalog
        List {
            Section {
                Text(ReportSteps.sentLine)
                    .accessibilityIdentifier("reportDetail.sent")
                Text("Reported \(DisplayFormat.day(CalendarDate(report.reportedAt)))")
                    .foregroundStyle(.inkSecondary)
            }

            Section {
                if let tier = catalog.tier(details.urgencyTier) {
                    TierHeadline(tier: tier)
                }
                buildingRow
                if let unit = details.unit {
                    LabeledContent("Unit", value: unit)
                }
                Text("Noticed \(DisplayFormat.day(details.startedOn))")
                Text(landlordLine)
            } header: {
                SectionHeader("Problem")
            }

            Section {
                Text(details.description)
            } header: {
                SectionHeader("Description")
            }

            if !report.attachments.isEmpty {
                ReportPhotosDetailSection(attachments: report.attachments)
            }

            ifNotFixed
            letterSection

            Section {
                NavigationLink("What happens to your report", value: AppRoute.privacy)
                    .accessibilityIdentifier("reportDetail.privacy")
            }
        }
        .listStyle(.insetGrouped)
        .font(.hhBody)
        .navigationTitle(problem.title)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("reportDetail.list")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("More", systemImage: "ellipsis") {
                    Button("Delete from this device", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
                        .accessibilityIdentifier("reportDetail.delete")
                }
            }
        }
        .confirmationDialog("Delete this report from this device?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive, action: delete)
        }
        .alert("Couldn't save the letter", isPresented: $isShowingLetterError) {
            Button("OK", role: .cancel) {}
        }
    }

    @ViewBuilder private var buildingRow: some View {
        let place = model.catalog.placeLine(report.details.building)
        if case .catalog(let id) = report.details.building {
            NavigationLink(place, value: AppRoute.building(id: id))
        } else {
            Text(place)
        }
    }

    private var landlordLine: String {
        let contact = report.details.priorContact
        return switch (contact.kind, contact.date) {
        case (.verbal, let date?): "Landlord told \(DisplayFormat.day(date)), in person or by phone"
        case (.written, let date?): "Landlord told \(DisplayFormat.day(date)), in writing"
        default: "Landlord not told yet"
        }
    }

    private var ifNotFixed: some View {
        Section {
            Text("If the problem remains, you can ask the City to inspect. The City asks tenants to tell their landlord first. If the City finds a violation, it issues a notice with a correction date.")
            NavigationLink(value: AppRoute.cityRequest(details: report.details)) {
                Label("Prepare a City inspection request", systemImage: "checklist")
                    .font(.hhHeadline)
                    .foregroundStyle(.accent)
            }
            .accessibilityIdentifier("reportDetail.cityRequest")
            Text("Talk to a Rent Board counselor about repairs, rent, and your options.")
            RentBoardCallLink(id: "reportDetail.rentBoardCall")
        } header: {
            SectionHeader("If it isn't fixed")
        }
    }

    private var letterSection: some View {
        Section {
            if let letter = model.letters.first(where: { $0.reportId == report.id }) {
                NavigationLink(value: AppRoute.letter(id: letter.id)) {
                    LabeledContent("Letter to your landlord", value: "Written \(DisplayFormat.day(letter.createdOn))")
                }
                .accessibilityIdentifier("reportDetail.letter")
            } else {
                Button(action: writeLetter) {
                    LabeledContent("Letter to your landlord", value: "Not written yet")
                }
                .foregroundStyle(.ink)
                .accessibilityIdentifier("reportDetail.letter")
            }
        } header: {
            SectionHeader("Letter")
        }
    }

    private func writeLetter() {
        let letter = model.letterComposer.makeLetter(from: report.details, reportId: report.id, now: model.now, today: model.today)
        Task {
            do {
                try await model.add(letter)
                model.pushOnCurrentTab(.letter(id: letter.id))
            } catch {
                Logger.app.error("Couldn't save the letter: \(error)")
                isShowingLetterError = true
            }
        }
    }

    private func delete() {
        Task {
            do {
                try await model.deleteReport(report.id)
            } catch {
                Logger.app.error("Couldn't delete the report: \(error)")
            }
        }
    }
}

private extension AppModel {
    func pushOnCurrentTab(_ route: AppRoute) {
        switch selectedTab {
        case .home: homePath.append(route)
        case .browse: browsePath.append(route)
        case .myReports: myReportsPath.append(route)
        }
    }
}
