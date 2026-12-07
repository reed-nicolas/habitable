import Foundation

/// Data spec 9: the plain-text repair letter and its suggested subject and text.
struct LetterComposer: Sendable {
    let catalog: Catalog

    func makeLetter(id: UUID = UUID(), from details: IssueDetails, reportId: UUID?, now: Date, today: CalendarDate) -> Letter {
        var letter = Letter(
            id: id,
            reportId: reportId,
            createdAt: now,
            updatedAt: now,
            createdOn: today,
            details: details,
            recipientName: "Property manager",
            tenantName: "",
            tenantAddress: defaultAddress(for: details),
            respondByEnabled: false,
            respondBy: defaultRespondBy(tier: details.urgencyTier, today: today),
            subject: "",
            text: "",
            textEdited: false
        )
        letter.subject = subject(for: letter)
        letter.text = text(for: letter)
        return letter
    }

    /// "Haste St, Unit 3": catalog streets have no number, so the letter screen asks for it.
    func defaultAddress(for details: IssueDetails) -> String {
        let street = switch details.building {
        case .catalog(let id): catalog.building(id)?.street ?? ""
        case .manual(let street): street
        }
        guard let unit = details.unit?.trimmingCharacters(in: .whitespaces), !unit.isEmpty else { return street }
        return "\(street), Unit \(unit)"
    }

    func defaultRespondBy(tier: UrgencyTier.ID, today: CalendarDate) -> CalendarDate {
        switch tier {
        case .emergency: today
        case .urgent: today.adding(days: 7)
        case .routine: today.adding(days: 14)
        }
    }

    func subject(for letter: Letter) -> String {
        "Repair request for \(letter.tenantAddress)"
    }

    func text(for letter: Letter) -> String {
        let details = letter.details
        let problem = catalog.problem(details.problemId)
        let place = switch details.building {
        case .catalog(let id): "in my unit at \(catalog.building(id)?.name ?? "")"
        case .manual: "in my home"
        }
        let opening = ["I'm writing to request a repair \(place).", problem?.letterSentence,
                       "I noticed the problem on \(DisplayFormat.longDay(details.startedOn))."]
            .compactMap { $0 }
            .joined(separator: " ")

        let contact: String? = switch (details.priorContact.kind, details.priorContact.date) {
        case (.verbal, let date?): "I contacted you about it in person or by phone on \(DisplayFormat.longDay(date))."
        case (.written, let date?): "I contacted you about it in writing on \(DisplayFormat.longDay(date))."
        default: nil
        }

        let paragraphs: [String?] = [
            DisplayFormat.longDay(letter.createdOn),
            "Dear \(letter.recipientName),",
            opening,
            details.description.trimmingCharacters(in: .whitespacesAndNewlines),
            contact,
            details.urgencyTier == .routine ? nil : "Please inspect and address this promptly.",
            problem?.mayRelateTo.map { "This may relate to \($0.text)." },
            "Please confirm receipt and let me know when you can inspect and repair this issue. Please contact me to arrange a time to enter.",
            letter.respondByEnabled ? letter.respondBy.map { "I'd appreciate a reply by \(DisplayFormat.longDay($0))." } : nil,
            ["Thank you,", letter.tenantName.isEmpty ? "[Your name]" : letter.tenantName, letter.tenantAddress, "Berkeley, CA"]
                .joined(separator: "\n"),
        ]
        return paragraphs.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: "\n\n")
    }
}

extension Letter {
    /// Details changes update the subject and text until the student edits either one.
    mutating func refreshSuggestedText(using composer: LetterComposer) {
        guard !textEdited else { return }
        subject = composer.subject(for: self)
        text = composer.text(for: self)
    }

    /// The default date is set when the letter is made, so turning it on later moves a date that has passed.
    /// A saved letter keeps its date until the student changes it, so the letter's text never shifts on its own.
    mutating func setRespondByEnabled(_ isOn: Bool, today: CalendarDate, using composer: LetterComposer) {
        respondByEnabled = isOn
        if isOn, respondBy.map({ $0 < today }) ?? true {
            respondBy = composer.defaultRespondBy(tier: details.urgencyTier, today: today)
        }
        refreshSuggestedText(using: composer)
    }

    /// A picked date is never before today.
    mutating func setRespondBy(_ date: CalendarDate, today: CalendarDate, using composer: LetterComposer) {
        respondBy = max(date, today)
        refreshSuggestedText(using: composer)
    }

    mutating func resetToSuggestedText(using composer: LetterComposer) {
        textEdited = false
        refreshSuggestedText(using: composer)
    }
}
