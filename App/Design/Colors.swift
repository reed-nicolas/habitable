import SwiftUI

/// Style guide section 2. Each token is an asset-catalog colour with light and dark values.
/// `background`, `fill` and `separator` would clash with SwiftUI's own shape styles, so their Swift names differ.
extension ShapeStyle where Self == Color {
    static var plainBackground: Color { Color("background") }
    static var groupedBackground: Color { Color("groupedBackground") }
    static var surface: Color { Color("surface") }
    static var neutralFill: Color { Color("fill") }
    static var subtleFill: Color { Color("fillSubtle") }
    static var hairline: Color { Color("separator") }

    static var ink: Color { Color("ink") }
    static var inkSecondary: Color { Color("inkSecondary") }
    static var inkTertiary: Color { Color("inkTertiary") }

    static var accent: Color { Color("AccentColor") }
    static var accentTint: Color { Color("accentTint") }
    static var buttonFill: Color { Color("buttonFill") }
    static var onButton: Color { Color("onButton") }
    static var gold: Color { Color("gold") }
    static var onGold: Color { Color("onGold") }
    static var hero: Color { Color("hero") }
    static var heroInk: Color { Color("heroInk") }
    static var heroInkSecondary: Color { Color("heroInkSecondary") }
    static var scoreBar: Color { Color("scoreBar") }

    static var gradeA: Color { Color("gradeA") }
    static var gradeB: Color { Color("gradeB") }
    static var gradeC: Color { Color("gradeC") }
    static var statusGood: Color { Color("gradeA") }
    static var statusCritical: Color { Color("gradeC") }
    static var statusCaution: Color { Color("statusCaution") }
    static var criticalTint: Color { Color("criticalTint") }
    static var cautionTint: Color { Color("cautionTint") }
    static var onGrade: Color { Color("onGrade") }
}

extension Grade {
    var color: Color {
        switch self {
        case .a: .gradeA
        case .b: .gradeB
        case .c: .gradeC
        }
    }
}
