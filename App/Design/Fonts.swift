import SwiftUI
import UIKit

/// Style guide section 3: Nunito for titles and headings, SF Pro for everything else.
extension Font {
    static let hhLargeTitle = nunito(.extraBold, size: 34, relativeTo: .largeTitle)
    static let hhTitle = nunito(.extraBold, size: 28, relativeTo: .title)
    static let hhTitle2 = nunito(.bold, size: 22, relativeTo: .title2)
    static let hhTitle3 = nunito(.bold, size: 20, relativeTo: .title3)
    /// The inline navigation bar title, for a view that draws it itself.
    static let hhNavigationTitle = nunito(.bold, size: 17, relativeTo: .headline)

    static let hhHeadline = Font.headline
    static let hhBody = Font.body
    static let hhSubheadline = Font.subheadline
    static let hhFootnote = Font.footnote
    static let hhCaption = Font.caption

    /// SF Pro Rounded Black, for grade letters only.
    static func gradeLetter(badgeSize: CGFloat) -> Font {
        .system(size: badgeSize * 0.58, weight: .black, design: .rounded)
    }

    /// Falls back to SF Pro Rounded if the bundled font is missing, keeping Dynamic Type.
    private static func nunito(_ face: Nunito, size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        guard UIFont(name: face.rawValue, size: size) != nil else {
            return .system(style, design: .rounded, weight: face == .extraBold ? .heavy : .bold)
        }
        return .custom(face.rawValue, size: size, relativeTo: style)
    }
}

/// PostScript names of the bundled static instances, checked in each font file's name table.
enum Nunito: String, CaseIterable {
    case bold = "Nunito-Bold"
    case extraBold = "Nunito-ExtraBold"

    static var isAvailable: Bool {
        allCases.allSatisfy { UIFont(name: $0.rawValue, size: 17) != nil }
    }

    /// Navigation bar titles use Nunito, set once without touching the bar's glass background.
    @MainActor static func styleNavigationBars() {
        assert(isAvailable, "Nunito isn't registered. Check UIAppFonts and the PostScript names.")
        guard let large = UIFont(name: extraBold.rawValue, size: 34),
              let inline = UIFont(name: bold.rawValue, size: 17)
        else { return }
        let appearance = UINavigationBar.appearance()
        appearance.largeTitleTextAttributes = [
            .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large),
            .foregroundColor: UIColor.label,
        ]
        appearance.titleTextAttributes = [
            .font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: inline),
            .foregroundColor: UIColor.label,
        ]
    }
}
