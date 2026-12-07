import SwiftUI

/// Style guide section 5. The state text always accompanies the badge.
struct GradeBadge: View {
    enum Mark: Equatable {
        case grade(Grade)
        case partial
        case notInspected
    }

    let mark: Mark
    let accessibilityText: String
    @ScaledMetric private var size: CGFloat

    init(mark: Mark, size: CGFloat, accessibilityLabel: String) {
        self.mark = mark
        accessibilityText = accessibilityLabel
        _size = ScaledMetric(wrappedValue: size, relativeTo: .title)
    }

    init(_ assessment: BuildingAssessment, size: CGFloat) {
        let mark: Mark = switch assessment.state {
        case .graded: .grade(assessment.grade!)
        case .partial: .partial
        case .notInspected: .notInspected
        }
        self.init(mark: mark, size: size, accessibilityLabel: assessment.badgeAccessibilityLabel)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * Design.Size.badgeCornerRatio, style: .continuous)
        ZStack {
            switch mark {
            case .grade(let grade):
                shape.fill(grade.color)
                Text(grade.rawValue)
                    .font(.gradeLetter(badgeSize: size))
                    .foregroundStyle(.onGrade)
            case .partial:
                dashed(shape)
                Image(systemName: "circle.lefthalf.filled")
                    .font(.system(size: size * 0.42))
                    .foregroundStyle(.inkSecondary)
            case .notInspected:
                dashed(shape)
                Text("–")
                    .font(.system(size: size * 0.5, weight: .semibold))
                    .foregroundStyle(.inkSecondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private func dashed(_ shape: RoundedRectangle) -> some View {
        shape.strokeBorder(.inkTertiary, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
    }
}
