import SwiftUI
import os

/// S18 My Reports, the My Reports tab root, with the iPad split view.
struct MyReportsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            MyReportsList()
        } detail: {
            NavigationStack(path: $model.myReportsPath) {
                Group {
                    switch model.myReportsSelection {
                    case .report(let id): ReportDetailView(reportID: id)
                    case .letter(let id): LetterView(letterID: id)
                    case nil:
                        ContentUnavailableView("Choose a report or letter", systemImage: "doc.text")
                    }
                }
                .appRouteDestinations()
            }
        }
    }
}

/// A read-only list: nothing here sets a status.
private struct MyReportsList: View {
    @Environment(AppModel.self) private var model
    @State private var pendingDelete: MyItemID?
    @State private var isShowingPrivacy = false

    var body: some View {
        @Bindable var model = model
        let reports = model.reports.sorted { $0.reportedAt > $1.reportedAt }
        let letters = model.letters.sorted { $0.createdAt > $1.createdAt }
        let isEmpty = reports.isEmpty && letters.isEmpty
        List(selection: $model.myReportsSelection) {
            if !reports.isEmpty {
                Section {
                    ForEach(reports) { report in
                        ReportRow(report: report)
                            .tag(MyItemID.report(report.id))
                            .listRowBackground(rowBackground(.report(report.id)))
                            .swipeActions { deleteButton(.report(report.id)) }
                            .accessibilityIdentifier("myReports.row.\(report.id)")
                    }
                } header: {
                    SectionHeader("Reports")
                        .accessibilityIdentifier("myReports.reports")
                }
            }
            if !letters.isEmpty {
                Section {
                    ForEach(letters) { letter in
                        LetterRow(letter: letter)
                            .tag(MyItemID.letter(letter.id))
                            .listRowBackground(rowBackground(.letter(letter.id)))
                            .swipeActions { deleteButton(.letter(letter.id)) }
                            .accessibilityIdentifier("myReports.row.\(letter.id)")
                    }
                } header: {
                    SectionHeader("Letters")
                        .accessibilityIdentifier("myReports.letters")
                }
            }
        }
        .listStyle(.insetGrouped)
        .accessibilityIdentifier("myReports.list")
        .overlay {
            if isEmpty {
                ContentUnavailableView {
                    Label("No reports yet", systemImage: "doc.text")
                } description: {
                    Text("If something's wrong where you live, get next steps, write to your landlord, or report it.")
                } actions: {
                    Button("Report a problem") { model.present(.reportFlow(prefillBuildingID: nil)) }
                        .buttonStyle(.borderedProminent)
                        .tint(.buttonFill)
                        .foregroundStyle(.onButton)
                }
            }
        }
        .navigationTitle("My Reports")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { AccountMenu(isShowingPrivacy: $isShowingPrivacy) }
            if !isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("Report a problem", systemImage: "plus") { model.present(.reportFlow(prefillBuildingID: nil)) }
                        .accessibilityIdentifier("myReports.new")
                }
            }
        }
        // Pushed from the list column, so going back on iPhone returns to the list rather than an empty detail.
        .navigationDestination(isPresented: $isShowingPrivacy) { PrivacyView() }
        .confirmationDialog(
            pendingDelete?.deletePrompt ?? "",
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { item in
            Button("Delete", role: .destructive) { delete(item) }
        }
    }

    /// Style guide: the iPad selected row is `accentTint`; the others stay on the card surface.
    private func rowBackground(_ item: MyItemID) -> Color {
        model.myReportsSelection == item ? .accentTint : .surface
    }

    private func deleteButton(_ item: MyItemID) -> some View {
        Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = item }
    }

    private func delete(_ item: MyItemID) {
        Task {
            do {
                switch item {
                case .report(let id): try await model.deleteReport(id)
                case .letter(let id): try await model.deleteLetter(id)
                }
            } catch {
                Logger.app.error("Couldn't delete: \(error)")
            }
        }
    }
}

private struct AccountMenu: View {
    @Binding var isShowingPrivacy: Bool
    @Environment(AppModel.self) private var model

    var body: some View {
        Menu("Account", systemImage: "person.crop.circle") {
            if model.isSignedIn {
                Button("Signed in with CalNet") {}
                    .disabled(true)
            } else {
                Button("Sign in") { model.present(.signIn) }
            }
            Button("What happens to your report") { isShowingPrivacy = true }
            if model.isSignedIn {
                Button("Sign out") { model.signOut() }
                    .accessibilityIdentifier("myReports.signOut")
            }
        }
        .accessibilityIdentifier("myReports.account")
    }
}

/// Problem, building and unit, urgency, and the day it was reported.
struct ReportRow: View {
    let report: Report
    @Environment(AppModel.self) private var model

    var body: some View {
        let catalog = model.catalog
        Label {
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text(catalog.problem(report.details.problemId)?.title ?? "")
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                Text(catalog.buildingAndUnit(report.details))
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                if let tier = catalog.tier(report.details.urgencyTier) {
                    UrgencyBadge(tier: tier)
                        .padding(.vertical, Design.Space.xxs)
                }
                Text("Reported \(DisplayFormat.day(CalendarDate(report.reportedAt)))")
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
            }
        } icon: {
            RowIcon(systemImage: report.details.issueCategory.symbolName)
        }
        .accessibilityElement(children: .combine)
    }
}

/// A letter: problem, building and unit, and the day it was written.
struct LetterRow: View {
    let letter: Letter
    @Environment(AppModel.self) private var model

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text(model.catalog.problem(letter.details.problemId)?.title ?? "")
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                Text(model.catalog.buildingAndUnit(letter.details))
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                Text("Letter written \(DisplayFormat.day(letter.createdOn))")
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
            }
        } icon: {
            RowIcon(systemImage: "doc.text")
        }
        .accessibilityElement(children: .combine)
    }
}

private extension MyItemID {
    var deletePrompt: String {
        switch self {
        case .report: "Delete this report from this device?"
        case .letter: "Delete this letter?"
        }
    }
}
