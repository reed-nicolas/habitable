import SwiftUI

/// S4 section 1 and 2: the dated grade with provenance, its notes, the critical callout and the top finding.
struct GradeCard: View {
    let assessment: BuildingAssessment

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            HStack(alignment: .top) {
                summary
                NavigationLink(value: AppRoute.ratings(section: nil)) {
                    Label("How grades work", systemImage: "info.circle")
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .foregroundStyle(.accent)
                        .frame(width: Design.Size.minHit, height: Design.Size.minHit)
                }
                .accessibilityIdentifier("building.ratingsInfo")
            }
            notes
            if let line = assessment.reinspectionLine {
                ReinspectionLink(buildingID: assessment.id, line: line)
            }
            if let critical = assessment.openCriticals.first {
                CriticalCallout(buildingID: assessment.id, located: critical, gradingInspectionID: assessment.anchor?.id)
            }
            topFinding
        }
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("building.gradeCard")
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            HStack(spacing: Design.Space.s) {
                GradeBadge(assessment, size: Design.Size.badgeLarge)
                    .accessibilityIdentifier("building.gradeBadge")
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text(assessment.stateText)
                        .font(.hhTitle2)
                        .foregroundStyle(.ink)
                    if let score = assessment.displayedScore {
                        Text("\(score)/100")
                            .font(.hhSubheadline)
                            .foregroundStyle(.ink)
                    }
                }
                .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                ForEach(provenanceLines, id: \.self) { line in
                    Text(line)
                }
            }
            .font(.hhFootnote)
            .foregroundStyle(.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var provenanceLines: [String] {
        switch assessment.state {
        case .graded:
            return [assessment.basisLine, assessment.scopeLine].compactMap { $0 }
        case .partial:
            var lines = [assessment.basisLine, assessment.scopeLine].compactMap { $0 } + assessment.partialReasons.map(\.text)
            if !assessment.isCityOnly { lines.append("A full grade needs a complete inspection from the past 18 months.") }
            return lines
        case .notInspected:
            return ["No qualifying inspection record is available."]
        }
    }

    @ViewBuilder private var notes: some View {
        if let capFinding = assessment.capFinding {
            Label {
                Text("Capped at C: \(capFinding.title) was found at inspection.")
                    .foregroundStyle(.statusCritical)
            } icon: {
                CriticalGlyph()
            }
            .labelStyle(.tight)
            .font(.hhFootnote.weight(.semibold))
        }
        if let line = assessment.correctionsLine {
            note(line, symbol: "checkmark.circle.fill", color: .statusGood)
        }
        if let line = assessment.sinceLastGradeLine {
            let anyOpen = assessment.findingsSinceGrade.contains { !$0.isResolved }
            note(line, symbol: anyOpen ? "exclamationmark.circle.fill" : "checkmark.circle.fill",
                 color: anyOpen ? .statusCaution : .statusGood)
                .accessibilityIdentifier("building.sinceLastGrade")
        }
        if let checklist = assessment.ownerChecklist {
            Label {
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text("Owner self-inspection checklist, \(DisplayFormat.month(checklist.inspectedOn.yearMonth))")
                        .foregroundStyle(.ink)
                    Text("Not verified, so it doesn't count toward a grade.")
                        .foregroundStyle(.inkSecondary)
                }
            } icon: {
                Image(systemName: "checklist").foregroundStyle(.inkSecondary)
            }
            .labelStyle(.tight)
            .font(.hhFootnote)
            .accessibilityElement(children: .combine)
        }
    }

    private func note(_ text: String, symbol: String, color: Color) -> some View {
        Label {
            Text(text).foregroundStyle(.ink)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .labelStyle(.tight)
        .font(.hhFootnote)
    }

    private var calloutShowsTopFinding: Bool {
        assessment.topFinding != nil && assessment.topFinding?.id == assessment.openCriticals.first?.id
    }

    @ViewBuilder private var topFinding: some View {
        if assessment.state != .notInspected, !calloutShowsTopFinding {
            Divider().overlay(.hairline)
            if let top = assessment.topFinding {
                NavigationLink(value: AppRoute.finding(buildingID: assessment.id, findingID: top.id)) {
                    HStack(alignment: .top, spacing: Design.Space.s) {
                        Image(systemName: top.finding.category.symbol)
                            .foregroundStyle(.statusCaution)
                            .frame(width: Design.Space.l)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: Design.Space.xxs) {
                            Text("**Top finding:** \(top.finding.title)")
                                .font(.hhSubheadline)
                                .foregroundStyle(.ink)
                            Text(top.finding.statusAndLocation)
                                .font(.hhFootnote)
                                .foregroundStyle(.inkSecondary)
                            if let source = assessment.topFindingSource {
                                Text(source)
                                    .font(.hhFootnote)
                                    .foregroundStyle(.inkSecondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("building.topFinding")
            } else {
                Text("No open findings")
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                    .accessibilityIdentifier("building.topFinding")
            }
        }
    }
}

/// "Commission reinspection requested · Dec 2", neutral, opening S23.
private struct ReinspectionLink: View {
    let buildingID: String
    let line: String

    var body: some View {
        NavigationLink(value: AppRoute.reinspection(buildingID: buildingID)) {
            HStack {
                Label {
                    Text(line).foregroundStyle(.ink)
                } icon: {
                    Image(systemName: "arrow.clockwise").foregroundStyle(.accent)
                }
                .labelStyle(.tight)
                .font(.hhFootnote)
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .frame(minHeight: Design.Size.minHit)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("building.reinspection")
    }
}

/// The red octagon line under the grade: the first open critical finding from any inspection.
private struct CriticalCallout: View {
    let buildingID: String
    let located: LocatedFinding
    let gradingInspectionID: String?

    var body: some View {
        NavigationLink(value: AppRoute.finding(buildingID: buildingID, findingID: located.id)) {
            HStack(spacing: Design.Space.s) {
                CriticalGlyph()
                    .font(.title)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text("Critical finding")
                        .font(.hhFootnote.weight(.semibold))
                        .foregroundStyle(.statusCritical)
                    Text(located.finding.title)
                        .font(.hhHeadline)
                        .foregroundStyle(.ink)
                    Text(located.finding.statusAndLocation)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                    if located.inspection.id != gradingInspectionID {
                        Text("Found at the \(located.inspection.kindInSentence) of \(DisplayFormat.month(located.inspection.inspectedOn.yearMonth))")
                            .font(.hhFootnote)
                            .foregroundStyle(.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .padding(Design.Space.s)
            .background(.criticalTint, in: .rect(cornerRadius: Design.Radius.tile))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("building.critical")
    }
}
