import SwiftUI
import os

/// S20 Letter: a plain-text repair letter the student edits, then copies or shares.
struct LetterView: View {
    let letterID: UUID
    /// Inside the report sheet, "Done" dismisses the sheet.
    var onDone: (() -> Void)?
    @Environment(AppModel.self) private var model

    var body: some View {
        if let letter = model.letter(letterID) {
            LetterEditor(saved: letter, onDone: onDone)
                .id(letterID)
        } else {
            ContentUnavailableView("Letter not found", systemImage: "doc.text")
        }
    }
}

/// Edits a copy of the letter and autosaves it (data spec 9.4).
private struct LetterEditor: View {
    let onDone: (() -> Void)?
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var letter: Letter
    @State private var lastSaved: Letter
    @State private var saveFailed = false
    @State private var isConfirmingReset = false
    @State private var pendingSave: Task<Void, Never>?
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The latest save. Each one waits for the one before, so writes land in order and `lastSaved` stays accurate.
    @State private var lastSave: Task<Void, Never>?

    init(saved: Letter, onDone: (() -> Void)?) {
        _letter = State(initialValue: saved)
        _lastSaved = State(initialValue: saved)
        self.onDone = onDone
    }

    var body: some View {
        Form {
            Section {
                field("To", text: detail(\.recipientName), prompt: "Property manager", id: "letter.recipient")
                field("Your name", text: detail(\.tenantName), prompt: "Your name", id: "letter.tenantName")
                    .textContentType(.name)
                field("Your address", text: detail(\.tenantAddress), prompt: "Your address", id: "letter.tenantAddress")
                    .textContentType(.streetAddressLine1)
            } header: {
                SectionHeader("Details")
            }

            Section {
                Toggle("Ask for a reply by a date", isOn: respondByEnabled)
                    .accessibilityIdentifier("letter.respondByToggle")
                if letter.respondByEnabled {
                    // A reopened letter's date may have passed; the range keeps it so the picker matches the letter.
                    DatePicker("Reply by", selection: respondByDate, in: min(letter.respondBy ?? model.today, model.today).date...,
                               displayedComponents: .date)
                        .environment(\.timeZone, CalendarDate.calendar.timeZone)
                        .accessibilityIdentifier("letter.respondByDate")
                }
            } footer: {
                Text("Pick a date that fits the problem. This is your request, not a legal deadline.")
            }

            Section {
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text("Subject")
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                    TextField("Subject", text: edited(\.subject))
                        .accessibilityIdentifier("letter.subject")
                }
                TextField("Letter", text: edited(\.text), axis: .vertical)
                    .lineLimit(12...)
                    .accessibilityIdentifier("letter.body")
            } header: {
                SectionHeader("Letter")
            } footer: {
                Text("Use the repair contact in your lease. If you email or text, save the message and any reply. For a clear record, also send a signed, dated letter and keep proof it was received, such as a certified-mail return receipt.")
            }
        }
        .font(.hhBody)
        .scrollDismissesKeyboard(.interactively)
        .accessibilityIdentifier("letter.form")
        .safeAreaBar(edge: .bottom) { actionBar }
        .navigationTitle("Letter")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .confirmationDialog("Replace your edits with the suggested letter?", isPresented: $isConfirmingReset, titleVisibility: .visible) {
            Button("Replace", role: .destructive) {
                letter.resetToSuggestedText(using: model.letterComposer)
            }
        }
        .onChange(of: letter) { scheduleSave() }
        .onChange(of: scenePhase) { if scenePhase != .active { saveNow() } }
        .onDisappear(perform: saveNow)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu("More", systemImage: "ellipsis") {
                Button("Reset to suggested text", systemImage: "arrow.counterclockwise") { isConfirmingReset = true }
                    .accessibilityIdentifier("letter.reset")
            }
        }
        if let onDone {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", systemImage: "checkmark") {
                    Task {
                        await flush()
                        if !saveFailed { onDone() }
                    }
                }
                .accessibilityIdentifier("letter.done")
            }
        }
    }

    /// What the letter still needs before it's sent: the student's name and, for catalog streets, the street number.
    private var missingDetails: [String] {
        var missing: [String] = []
        // After a hand edit the text stops following Details, so only the text itself can show what's missing.
        if letter.textEdited {
            if letter.text.contains("[Your name]") { missing.append("your name") }
            return missing
        }
        if letter.tenantName.trimmingCharacters(in: .whitespaces).isEmpty {
            missing.append("your name")
        }
        if case .catalog = letter.details.building, letter.tenantAddress.first?.isNumber != true {
            missing.append("your street number")
        }
        return missing
    }

    private var actionBar: some View {
        VStack(spacing: Design.Space.xs) {
            if !missingDetails.isEmpty {
                Label("Add \(serialList(missingDetails)) before you send this letter.", systemImage: "exclamationmark.circle.fill")
                    .labelStyle(.tight)
                    .font(.hhFootnote.weight(.semibold))
                    .foregroundStyle(.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("letter.missingDetails")
            }
            if typeSize.isAccessibilitySize {
                // The viewer shows the content as drawn, so it is given the titles the icon-only buttons hide.
                HStack(spacing: Design.Space.s) {
                    copyButton.accessibilityShowsLargeContentViewer {
                        Label("Copy", systemImage: "doc.on.doc").labelStyle(.titleAndIcon)
                    }
                    shareButton.accessibilityShowsLargeContentViewer {
                        Label("Share", systemImage: "square.and.arrow.up").labelStyle(.titleAndIcon)
                    }
                }
                .labelStyle(.iconOnly)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Design.Space.s) { copyButton; shareButton }
                    VStack(spacing: Design.Space.s) { copyButton; shareButton }
                }
            }
            saveStatus
        }
        .padding(.horizontal, Design.Space.m)
        .padding(.bottom, Design.Space.xs)
        .frame(maxWidth: Design.Size.readingWidth)
    }

    private var copyButton: some View {
        CopyButton {
            saveNow()
            return letter.copyText
        }
        .accessibilityIdentifier("letter.copy")
    }

    private var shareButton: some View {
        ShareLink(item: letter.text, subject: Text(letter.subject), preview: SharePreview(letter.subject)) {
            Label("Share", systemImage: "square.and.arrow.up")
                .font(.hhHeadline)
                .foregroundStyle(.onButton)
                .frame(maxWidth: .infinity, minHeight: Design.Size.prominentButtonHeight)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(.buttonFill)
        .simultaneousGesture(TapGesture().onEnded(saveNow))
        .accessibilityIdentifier("letter.share")
    }

    @ViewBuilder private var saveStatus: some View {
        if saveFailed {
            HStack(spacing: Design.Space.xs) {
                Text("Couldn't save the letter")
                    .foregroundStyle(.statusCritical)
                Button("Retry", action: saveNow)
                    .accessibilityIdentifier("letter.retry")
            }
            .font(.hhFootnote)
            .accessibilityIdentifier("letter.saveStatus")
        } else {
            Text("Saved on this device")
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
                .opacity(letter == lastSaved ? 1 : 0)
                .accessibilityHidden(letter != lastSaved)
                .accessibilityIdentifier("letter.saveStatus")
        }
    }

    private func field(_ title: String, text: Binding<String>, prompt: String, id: String) -> some View {
        LabeledContent(title) {
            TextField(title, text: text, prompt: Text(prompt))
                .multilineTextAlignment(.trailing)
                .accessibilityIdentifier(id)
        }
    }

    // MARK: - Editing

    /// A Details field: the subject and text follow it until the student edits either one.
    private func detail<Value>(_ keyPath: WritableKeyPath<Letter, Value>) -> Binding<Value> {
        Binding {
            letter[keyPath: keyPath]
        } set: { value in
            letter[keyPath: keyPath] = value
            letter.refreshSuggestedText(using: model.letterComposer)
        }
    }

    /// The subject or text: the first real change stops them following the Details.
    private func edited(_ keyPath: WritableKeyPath<Letter, String>) -> Binding<String> {
        Binding {
            letter[keyPath: keyPath]
        } set: { value in
            guard value != letter[keyPath: keyPath] else { return }
            letter[keyPath: keyPath] = value
            letter.textEdited = true
        }
    }

    private var respondByEnabled: Binding<Bool> {
        Binding {
            letter.respondByEnabled
        } set: { isOn in
            letter.setRespondByEnabled(isOn, today: model.today, using: model.letterComposer)
        }
    }

    private var respondByDate: Binding<Date> {
        Binding {
            (letter.respondBy ?? model.today).date
        } set: { date in
            letter.setRespondBy(CalendarDate(date), today: model.today, using: model.letterComposer)
        }
    }

    // MARK: - Saving

    private func scheduleSave() {
        pendingSave?.cancel()
        pendingSave = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            await commit()
        }
    }

    /// Commits pending edits now: before Copy, Share, leaving the screen and backgrounding.
    private func saveNow() {
        Task { await flush() }
    }

    /// Returns once the edits on screen are committed or have failed.
    private func flush() async {
        pendingSave?.cancel()
        pendingSave = nil
        await commit()
    }

    private func commit() async {
        let previous = lastSave
        let current = Task {
            await previous?.value
            await save()
        }
        lastSave = current
        await current.value
    }

    private func save() async {
        let edits = letter
        guard edits != lastSaved else { return }
        var updated = edits
        updated.updatedAt = .now
        do {
            try await model.update(updated)
            lastSaved = edits
            saveFailed = false
        } catch {
            Logger.app.error("Couldn't save the letter: \(error)")
            saveFailed = true
        }
    }
}
