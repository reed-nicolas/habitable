import SwiftUI
import os

/// S16 Report flow (R1 to R4), a sheet with its own stack.
struct ReportFlowView: View {
    @Environment(AppModel.self) private var model
    @State private var flow: ReportFlow

    init(prefillBuildingID: String?) {
        _flow = State(initialValue: ReportFlow(prefillBuildingID: prefillBuildingID))
    }

    var body: some View {
        @Bindable var flow = flow
        NavigationStack(path: $flow.path) {
            Group {
                if let reportID = flow.sentReportID {
                    WhatHappensNextView(reportID: reportID)
                } else {
                    ProblemListView()
                }
            }
            .navigationDestination(for: ReportFlow.Step.self) { step in
                switch step {
                case .guidance(let problemID): GuidanceView(problemID: problemID)
                case .form(let mode): ReportFormView(mode: mode)
                case .signIn: FlowSignInView()
                case .buildingPicker: BuildingPickerView()
                case .manualAddress: ManualAddressView()
                case .letter(let id): LetterView(letterID: id, onDone: { model.activeSheet = nil })
                }
            }
            .appRouteDestinations()
        }
        .environment(flow)
        .tint(.accent)
        .presentationDetents([.large])
        .presentationSizing(.form)
        .interactiveDismissDisabled(flow.sentReportID != nil || flow.hasChanges || flow.isSending)
        .confirmationDialog("Discard this report?", isPresented: $flow.isConfirmingDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) {
                flow.cancelPhotoImport()
                model.activeSheet = nil
            }
            Button("Keep editing", role: .cancel) {}
        }
        .alert("Couldn't save your report", isPresented: $flow.isShowingSendError) {
            Button("Try again") { Task { await flow.send(using: model) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your report is still here. Try again.")
        }
        .alert("Couldn't save the letter", isPresented: $flow.isShowingLetterError) {
            Button("OK", role: .cancel) {}
        }
        .onAppear(perform: applyDemoEntry)
    }

    private func applyDemoEntry() {
        #if DEBUG
        guard let entry = model.demoReportEntry else { return }
        model.demoReportEntry = nil
        switch entry {
        case .guidance(let problemID):
            flow.path.append(ReportFlow.Step.guidance(problemID: problemID))
        case .form(let details):
            flow.draft.fill(with: details)
            flow.path.append(ReportFlow.Step.guidance(problemID: details.problemId))
            flow.path.append(ReportFlow.Step.form(.report))
        case .whatHappensNext(let reportID):
            flow.sentReportID = reportID
        }
        #endif
    }
}

/// The flow's navigation and its one draft, kept across every push (screen spec S16).
@MainActor
@Observable
final class ReportFlow {
    enum Step: Hashable {
        case guidance(problemID: String)
        case form(ReportFormView.Mode)
        case signIn
        case buildingPicker
        case manualAddress
        case letter(UUID)
    }

    let draft: ReportDraft
    var path = NavigationPath()
    /// Set once the report is saved; R4 then replaces the whole stack, so there's no way back.
    var sentReportID: UUID?
    var isConfirmingDiscard = false
    var isShowingSendError = false
    var isShowingLetterError = false
    /// One picker batch at a time, so the three-photo cap holds and Send waits for it.
    var photoImport: Task<Void, Never>?
    private(set) var isSending = false

    init(prefillBuildingID: String?) {
        draft = ReportDraft(building: prefillBuildingID.map { .catalog(buildingId: $0) })
    }

    var isImportingPhotos: Bool { photoImport != nil }

    /// A photo selection still importing counts as a change from the moment the picker returns.
    var hasChanges: Bool { draft.hasChanges || isImportingPhotos }

    func cancel(model: AppModel) {
        guard !isSending else { return }
        if hasChanges {
            isConfirmingDiscard = true
        } else {
            model.activeSheet = nil
        }
    }

    /// A different problem starts its details over; the building and unit carry across.
    func selectProblem(_ problemID: String) {
        guard draft.problemID != problemID else { return }
        if draft.problemID != nil {
            cancelPhotoImport()
            draft.clearProblemDetails()
        }
        draft.problemID = problemID
    }

    /// Saves the draft as a sent report and shows R4. Returns false if the write failed, with the draft kept.
    @discardableResult
    func send(using model: AppModel) async -> Bool {
        guard !isSending, !isImportingPhotos, let details = draft.details(catalog: model.catalog, today: model.today) else { return false }
        isSending = true
        defer { isSending = false }
        let now = model.now
        let photos = draft.photos
        let attachments = photos.map {
            Attachment(id: $0.id, fileName: "\($0.id.uuidString).jpg", addedAt: now, pixelWidth: $0.pixelWidth, pixelHeight: $0.pixelHeight)
        }
        let files = Dictionary(uniqueKeysWithValues: zip(attachments.map(\.fileName), photos.map(\.jpeg)))
        let report = Report(id: UUID(), reportedAt: now, details: details, attachments: attachments)
        do {
            try await model.add(report, attachmentData: files)
        } catch {
            Logger.app.error("Couldn't save the report: \(error)")
            isShowingSendError = true
            return false
        }
        await linkDraftLetter(to: report, model: model)
        path = NavigationPath()
        sentReportID = report.id
        return true
    }

    /// R3 in letter mode: updates the letter made earlier in this flow for the same problem and place, or makes a new one, then opens it.
    func writeLetter(using model: AppModel) async {
        guard let details = draft.details(catalog: model.catalog, today: model.today) else { return }
        do {
            if var letter = draftLetter(for: details, model: model) {
                if letter.details != details {
                    letter.details = details
                    letter.refreshSuggestedText(using: model.letterComposer)
                    try await model.update(letter)
                }
                path.append(Step.letter(letter.id))
            } else {
                let letter = model.letterComposer.makeLetter(from: details, reportId: nil, now: model.now, today: model.today)
                try await model.add(letter)
                draft.letterID = letter.id
                path.append(Step.letter(letter.id))
            }
        } catch {
            Logger.app.error("Couldn't save the letter: \(error)")
            isShowingLetterError = true
        }
    }

    /// R4: a letter made from the sent report.
    func writeLetter(for report: Report, model: AppModel) async {
        let letter = model.letterComposer.makeLetter(from: report.details, reportId: report.id, now: model.now, today: model.today)
        do {
            try await model.add(letter)
            path.append(Step.letter(letter.id))
        } catch {
            Logger.app.error("Couldn't save the letter: \(error)")
            isShowingLetterError = true
        }
    }

    /// The draft's letter, only while the problem, building and unit still match, so it never carries another address.
    private func draftLetter(for details: IssueDetails, model: AppModel) -> Letter? {
        guard let letter = draft.letterID.flatMap(model.letter),
              letter.details.problemId == details.problemId,
              letter.details.building == details.building,
              letter.details.unit == details.unit
        else { return nil }
        return letter
    }

    /// A letter written earlier about the same problem, place, and start date, in this flow or before it, belongs to the report.
    /// "Something else" can cover different problems at one address, so only this flow's own letter links for it.
    private func linkDraftLetter(to report: Report, model: AppModel) async {
        let details = report.details
        let earlier = model.letters
            .filter {
                details.problemId != "other"
                    && $0.reportId == nil && $0.details.problemId == details.problemId
                    && $0.details.startedOn == details.startedOn
                    && $0.details.building == details.building && $0.details.unit == details.unit
            }
            .max { $0.updatedAt < $1.updatedAt }
        guard var letter = draftLetter(for: details, model: model) ?? earlier else { return }
        letter.reportId = report.id
        do {
            try await model.update(letter)
        } catch {
            Logger.app.error("Couldn't link the letter to the report: \(error)")
        }
    }
}

/// The problem, building and details the student enters, shared by the report and the letter.
@MainActor
@Observable
final class ReportDraft {
    var problemID: String?
    var building: BuildingReference?
    var unit = ""
    var startedOn: CalendarDate?
    var description = ""
    var priorContactKind: PriorContact.Kind = .none
    var priorContactDate: CalendarDate?
    var photos: [EncodedPhoto] = []
    var letterID: UUID?
    /// The manual address as typed, before "Done" makes it the building.
    var typedStreet = ""
    private let prefilledBuilding: BuildingReference?

    init(building: BuildingReference?) {
        self.building = building
        prefilledBuilding = building
    }

    /// True once the student typed or chose anything beyond the problem, so Cancel asks first.
    var hasChanges: Bool {
        building != prefilledBuilding || !typedStreet.isEmpty || !unit.isEmpty || startedOn != nil || !description.isEmpty
            || priorContactKind != .none || priorContactDate != nil || !photos.isEmpty
    }

    var isComplete: Bool {
        building != nil && !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Dates the student didn't change default to today.
    func details(catalog: Catalog, today: CalendarDate) -> IssueDetails? {
        guard isComplete, let building, let problem = problemID.flatMap(catalog.problem) else { return nil }
        let unit = unit.trimmingCharacters(in: .whitespaces)
        return IssueDetails(
            building: building,
            unit: unit.isEmpty ? nil : unit,
            problemId: problem.id,
            issueCategory: problem.issueCategory,
            urgencyTier: problem.tier,
            startedOn: startedOn ?? today,
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            priorContact: PriorContact(kind: priorContactKind, date: priorContactKind == .none ? nil : priorContactDate ?? today)
        )
    }

    func clearProblemDetails() {
        startedOn = nil
        description = ""
        priorContactKind = .none
        priorContactDate = nil
        photos = []
    }

    #if DEBUG
    func fill(with details: IssueDetails) {
        problemID = details.problemId
        building = details.building
        unit = details.unit ?? ""
        startedOn = details.startedOn
        description = details.description
        priorContactKind = details.priorContact.kind
        priorContactDate = details.priorContact.date
    }
    #endif
}

extension View {
    /// "Cancel" on every step; it asks first if anything was typed.
    func reportFlowCancel() -> some View {
        modifier(ReportFlowCancel())
    }
}

private struct ReportFlowCancel: ViewModifier {
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark") { flow.cancel(model: model) }
                    .disabled(flow.isSending)
            }
        }
    }
}
