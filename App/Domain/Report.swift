import Foundation

/// Data spec 10.2: the student's own reports and letters, saved on this device.
struct ReportsFile: Codable, Sendable, Equatable {
    static let currentSchemaVersion = 2

    var schemaVersion = currentSchemaVersion
    var reports: [Report] = []
    var letters: [Letter] = []

    var attachmentFileNames: Set<String> {
        Set(reports.flatMap(\.attachments).map(\.fileName))
    }
}

enum BuildingReference: Codable, Hashable, Sendable {
    case catalog(buildingId: String)
    case manual(street: String)

    private enum CodingKeys: String, CodingKey {
        case kind, buildingId, street
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(String.self, forKey: .kind) {
        case "catalog": self = .catalog(buildingId: try container.decode(String.self, forKey: .buildingId))
        case "manual": self = .manual(street: try container.decode(String.self, forKey: .street))
        case let kind: throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown kind \(kind)")
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .catalog(let buildingId):
            try container.encode("catalog", forKey: .kind)
            try container.encode(buildingId, forKey: .buildingId)
        case .manual(let street):
            try container.encode("manual", forKey: .kind)
            try container.encode(street, forKey: .street)
        }
    }
}

struct PriorContact: Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case none, verbal, written
    }

    var kind: Kind
    /// Required unless `kind` is `none`.
    var date: CalendarDate?
}

struct IssueDetails: Codable, Hashable, Sendable {
    var building: BuildingReference
    var unit: String?
    var problemId: String
    /// Copied from the problem when saved.
    var issueCategory: IssueCategory
    var urgencyTier: UrgencyTier.ID
    /// The day the student noticed the problem.
    var startedOn: CalendarDate
    var description: String
    var priorContact: PriorContact
}

/// Written once, when sent, and never edited: it has no status.
struct Report: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let reportedAt: Date
    let details: IssueDetails
    let attachments: [Attachment]
}

struct Attachment: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let fileName: String
    let addedAt: Date
    let pixelWidth: Int
    let pixelHeight: Int
}

struct Letter: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    var reportId: UUID?
    let createdAt: Date
    var updatedAt: Date
    /// The day the letter was made, so its text never changes by itself.
    let createdOn: CalendarDate
    var details: IssueDetails
    var recipientName: String
    var tenantName: String
    var tenantAddress: String
    var respondByEnabled: Bool
    var respondBy: CalendarDate?
    var subject: String
    var text: String
    var textEdited: Bool

    /// What Copy writes: the subject, a blank line, then the letter.
    var copyText: String { subject + "\n\n" + text }
}
