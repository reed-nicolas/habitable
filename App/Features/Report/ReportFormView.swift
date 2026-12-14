import SwiftUI

/// R3 The report, or the details for a letter or a City inspection request.
struct ReportFormView: View {
    enum Mode: Hashable {
        case report, letter, city
    }

    let mode: Mode
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow

    var body: some View {
        @Bindable var draft = flow.draft
        Form {
            Section {
                LabeledContent("Problem", value: draft.problemID.flatMap(model.catalog.problem)?.title ?? "")
                NavigationLink(value: ReportFlow.Step.buildingPicker) {
                    if let building = draft.building {
                        LabeledContent("Building", value: model.catalog.placeLine(building))
                    } else {
                        Text("Choose your building")
                            .foregroundStyle(.accent)
                    }
                }
                .accessibilityIdentifier("report.building")
                LabeledContent("Unit (optional)") {
                    TextField("Unit (optional)", text: $draft.unit, prompt: Text(""))
                        .multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("report.unit")
                }
            }

            Section {
                CalendarDatePicker("When did you notice it?", date: $draft.startedOn, upTo: model.today)
                    .accessibilityIdentifier("report.startedOn")
            }

            Section {
                TextField(
                    "What's happening?",
                    text: $draft.description,
                    prompt: Text("For example: The wall heater stopped working Sunday night. The bedroom is 58°F in the morning."),
                    axis: .vertical
                )
                .lineLimit(4...10)
                .accessibilityIdentifier("report.description")
            } header: {
                SectionHeader("What's happening?")
            }

            Section {
                Picker("Have you told your landlord?", selection: $draft.priorContactKind) {
                    Text("Not yet").tag(PriorContact.Kind.none)
                    Text("Yes, in person or by phone").tag(PriorContact.Kind.verbal)
                    Text("Yes, in writing").tag(PriorContact.Kind.written)
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("report.priorContact")
                if draft.priorContactKind != .none {
                    CalendarDatePicker("When?", date: $draft.priorContactDate, upTo: model.today)
                        .accessibilityIdentifier("report.priorContactDate")
                }
            } footer: {
                if mode == .report, draft.priorContactKind == .none {
                    Text("If it's safe, ask your landlord in writing first. A letter gives them a chance to fix it and gives you a dated record. You can still send this report now.")
                        .foregroundStyle(.inkSecondary)
                        .accessibilityIdentifier("report.askLandlordFirst")
                }
            }

            if mode == .report {
                ReportPhotosSection()

                Section {
                    Label {
                        Text("Published entries show the problem and month, not your name.")
                    } icon: {
                        Image(systemName: "lock")
                            .foregroundStyle(.inkSecondary)
                    }
                    .accessibilityIdentifier("report.privacy")
                    NavigationLink("What happens to your report", value: AppRoute.privacy)
                        .foregroundStyle(.accent)
                } header: {
                    SectionHeader("Privacy")
                }
            }

            Section {
                sendButton(isComplete: draft.isComplete)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
        .scrollDismissesKeyboard(.interactively)
        .disabled(flow.isSending)
        .navigationBarBackButtonHidden(flow.isSending)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .reportFlowCancel()
        .accessibilityIdentifier("report.form")
    }

    private var title: String {
        switch mode {
        case .report: "Report"
        case .letter: "Letter details"
        case .city: "City request details"
        }
    }

    private func sendButton(isComplete: Bool) -> some View {
        VStack(spacing: Design.Space.s) {
            switch mode {
            case .report:
                PrimaryButton("Send report", systemImage: "paperplane", action: send)
                    .disabled(flow.isImportingPhotos)
                    .accessibilityIdentifier("report.send")
            case .letter:
                PrimaryButton("Write letter", systemImage: "doc.text") {
                    Task { await flow.writeLetter(using: model) }
                }
                .accessibilityIdentifier("report.makeLetter")
            case .city:
                PrimaryButton("Prepare request", systemImage: "checklist") {
                    if let details = flow.draft.details(catalog: model.catalog, today: model.today) {
                        flow.path.append(AppRoute.cityRequest(details: details))
                    }
                }
                .accessibilityIdentifier("report.makeCityRequest")
            }
            if !isComplete {
                footnote("Choose your building and add a short description to continue.")
            }
            if mode == .report {
                footnote("When you send, the Housing Commission may publish the problem and month, without your name.")
                    .accessibilityIdentifier("report.consent")
            }
        }
        .disabled(!isComplete)
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.hhFootnote)
            .foregroundStyle(.inkSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    /// Sign-in comes only now, at send (screen spec 0.3).
    private func send() {
        if model.isSignedIn {
            Task { await flow.send(using: model) }
        } else {
            model.pendingAfterSignIn = .sendReport
            flow.path.append(ReportFlow.Step.signIn)
        }
    }
}

/// A date-only picker for a `CalendarDate` that defaults to today and can't pass it.
private struct CalendarDatePicker: View {
    let title: String
    @Binding var date: CalendarDate?
    let today: CalendarDate

    init(_ title: String, date: Binding<CalendarDate?>, upTo today: CalendarDate) {
        self.title = title
        _date = date
        self.today = today
    }

    var body: some View {
        DatePicker(
            title,
            selection: Binding(get: { (date ?? today).date }, set: { date = CalendarDate($0) }),
            in: ...today.date,
            displayedComponents: .date
        )
        .environment(\.timeZone, CalendarDate.calendar.timeZone)
    }
}
