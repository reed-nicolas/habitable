import Foundation

extension IssueCategory {
    /// Style guide section 11: the symbol for a reported problem.
    var symbolName: String {
        switch self {
        case .heating: "heater.vertical"
        case .hotWater: "shower"
        case .plumbing, .waterLeak: "drop"
        case .moldDamp: "humidity"
        case .pests: "ant"
        case .alarms: "sensor"
        case .gasElectrical: "bolt"
        case .fire: "flame"
        case .structure: "house"
        case .cooling: "fan"
        case .smoke: "aqi.medium"
        case .paint: "paintbrush"
        case .other: "ellipsis.circle"
        }
    }
}
