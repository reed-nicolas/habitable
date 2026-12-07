import SwiftUI

/// Style guide section 4: spacing, radius, size and motion tokens.
enum Design {
    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 24
        static let xl: CGFloat = 28
    }

    enum Radius {
        static let card: CGFloat = 26
        static let hero: CGFloat = 28
        static let tile: CGFloat = 18
        static let thumb: CGFloat = 14
    }

    enum Size {
        static let badgeLarge: CGFloat = 56
        static let badgeRow: CGFloat = 44
        static let badgeRowCompact: CGFloat = 40
        static let badgeInline: CGFloat = 32
        static let badgeHistory: CGFloat = 28
        static let badgeCornerRatio: CGFloat = 0.28
        static let octagonRow: CGFloat = 16
        static let minHit: CGFloat = 44
        static let prominentButtonHeight: CGFloat = 52
        static let heroButtonHeight: CGFloat = 50
        static let titleRule = CGSize(width: 32, height: 3)
        static let titleRuleGap: CGFloat = 9
        static let readingWidth: CGFloat = 680
        static let detailWidth: CGFloat = 720
        static let compareWidth: CGFloat = 1000
        static let listColumn: CGFloat = 390
        static let photoThumbnail: CGFloat = 80
    }

    enum Motion {
        static let quick = Animation.snappy(duration: 0.2)
    }
}
