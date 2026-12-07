import Foundation

struct UrgencyTier: Decodable, Sendable, Identifiable {
    let id: ID
    let title: String
    let shortTitle: String
    let intro: String
    let steps: [String]
    let sourceNumbers: [Int]

    enum ID: String, Codable, Sendable {
        case emergency, urgent, routine
    }
}

struct ReportProblem: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let groupId: String
    let issueCategory: IssueCategory
    let tier: UrgencyTier.ID
    let guidance: [String]
    let letterSentence: String
    let mayRelateTo: MayRelateTo?
    let explainerId: String?

    struct MayRelateTo: Decodable, Sendable {
        let sourceNumber: Int
        let text: String
    }
}

struct HealthExplainer: Decodable, Sendable, Identifiable {
    let id: String
    let title: String
    let summary: String
    let whatToDo: String
    let climateLink: String?
    let sourceNumbers: [Int]
}

struct Resource: Decodable, Sendable, Identifiable {
    let id: String
    let groupId: String
    let name: String
    let summary: String
    let phones: [Phone]
    let email: Email?
    let website: Website?
    let sourceNumbers: [Int]

    struct Phone: Decodable, Sendable {
        let label: String
        let number: String
        let display: String
    }

    struct Email: Decodable, Sendable {
        let label: String
        let address: String
    }

    struct Website: Decodable, Sendable {
        let label: String
        let url: URL
    }
}

struct Source: Decodable, Sendable, Identifiable {
    let number: Int
    let citation: String
    let links: [Link]

    var id: Int { number }

    struct Link: Decodable, Sendable {
        let label: String
        let url: URL
    }
}
