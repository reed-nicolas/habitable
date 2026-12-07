import SwiftUI

/// Style guide section 6. Rows look the same in Home, Browse and the iPad list.
struct BuildingRow: View {
    let assessment: BuildingAssessment
    var badgeSize: CGFloat = Design.Size.badgeRow
    @ScaledMetric(relativeTo: .footnote) private var octagonSize = Design.Size.octagonRow
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At accessibility sizes the badge sits above the text so a long building name keeps its words whole.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Design.Space.xs))
            : AnyLayout(HStackLayout(spacing: Design.Space.s))
        layout {
            GradeBadge(assessment, size: badgeSize)
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text(assessment.building.name)
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                Text("\(assessment.building.street), \(assessment.neighborhood.name)")
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                Text(assessment.rowSummary)
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
                fourthLine
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var fourthLine: some View {
        switch assessment.rowLine {
        case .critical:
            Label {
                Text(assessment.criticalLine ?? "")
                    .fontWeight(.semibold)
                    .foregroundStyle(.statusCritical)
            } icon: {
                CriticalGlyph()
                    .font(.system(size: octagonSize))
            }
            .font(.hhFootnote)
            .labelStyle(.tight)
        case .reinspection:
            Label {
                Text(assessment.reinspectionLine ?? "")
                    .foregroundStyle(.ink)
            } icon: {
                Image(systemName: "arrow.clockwise")
                    .foregroundStyle(.accent)
            }
            .font(.hhFootnote)
            .labelStyle(.tight)
        case .none:
            EmptyView()
        }
    }
}
