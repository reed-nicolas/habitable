import SwiftUI

/// S4 section 5: climate readiness in plain words, linking to the smoke and heat explainers.
struct ReadinessCard: View {
    let assessment: BuildingAssessment

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xxs) {
            Label("Climate readiness", systemImage: "leaf")
                .font(.hhHeadline)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
            if let readiness = assessment.basis?.climateReadiness, assessment.state != .notInspected {
                aspectRow(readiness.smoke, prefix: "Smoke", explainerID: "wildfire-smoke", id: "building.readiness.smoke")
                aspectRow(readiness.heat, prefix: "Heat", explainerID: "extreme-heat", id: "building.readiness.heat")
            } else {
                Text(assessment.readinessLine)
                    .font(.hhSubheadline)
                    .foregroundStyle(.ink)
            }
            Text("Part of the Smoke and heat readiness score, 10 of 100 points. Missing cooling or filtration never caps the grade.")
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
        }
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("building.readiness")
    }

    private func aspectRow(_ aspect: ClimateReadiness.Aspect, prefix: String, explainerID: String, id: String) -> some View {
        NavigationLink(value: AppRoute.explainer(id: explainerID)) {
            HStack {
                Label {
                    Text("\(prefix): \(aspect.text)").foregroundStyle(.ink)
                } icon: {
                    Image(systemName: aspect.met ? "checkmark.circle" : "info.circle")
                        .foregroundStyle(aspect.met ? .statusGood : .inkSecondary)
                }
                .font(.hhSubheadline)
                Spacer()
                Chevron()
            }
            .frame(minHeight: Design.Size.minHit)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}

/// S4 section 6: six category rows with a thin neutral bar when graded.
struct CategoriesCard: View {
    let assessment: BuildingAssessment
    let grading: Grading
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                stacked
            } else {
                grid
            }
        }
        .card(padding: Design.Space.m)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("building.categories")
    }

    /// At accessibility sizes the name sits over the score and the bar is dropped, since the score says the same.
    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(grading.categories.enumerated()), id: \.element.id) { index, category in
                if index > 0 {
                    Divider().overlay(.hairline)
                }
                let value = assessment.categoryValue(category, grading: grading)
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text(category.name)
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                    Text(value.text)
                        .font(.hhSubheadline.weight(.semibold))
                        .foregroundStyle(.ink)
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, minHeight: Design.Size.minHit, alignment: .leading)
                .padding(.vertical, Design.Space.xs)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(category.name), \(value.accessibility)")
            }
        }
    }

    private var grid: some View {
        Grid(alignment: .leading, horizontalSpacing: Design.Space.s, verticalSpacing: 0) {
            ForEach(Array(grading.categories.enumerated()), id: \.element.id) { index, category in
                if index > 0 {
                    Divider().overlay(.hairline)
                }
                let value = assessment.categoryValue(category, grading: grading)
                // Modifiers on a GridRow apply to each cell, so the name cell alone carries the spoken label.
                GridRow {
                    Image(systemName: category.id.symbol)
                        .foregroundStyle(.inkSecondary)
                        .frame(width: Design.Space.l)
                        .accessibilityHidden(true)
                    Text(category.name)
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                        .frame(maxWidth: .infinity, minHeight: Design.Size.minHit, alignment: .leading)
                        .accessibilityLabel("\(category.name), \(value.accessibility)")
                    if let fraction = value.fraction {
                        Gauge(value: fraction) { EmptyView() }
                            .gaugeStyle(.linearCapacity)
                            .controlSize(.mini)
                            .tint(.scoreBar)
                            .frame(width: Design.Size.badgeRow * 2)
                            .accessibilityHidden(true)
                    } else {
                        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    }
                    Text(value.text)
                        .font(.hhSubheadline.weight(.semibold))
                        .foregroundStyle(.ink)
                        .monospacedDigit()
                        .gridColumnAlignment(.trailing)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, Design.Space.xxs)
            }
        }
    }
}

/// S4 section 7: the grading inspection's findings, then newer and carried-forward groups (data spec 7.4).
struct FindingsSection: View {
    let assessment: BuildingAssessment

    var body: some View {
        CardSectionHeader(assessment.state == .partial && !assessment.isCityOnly ? "Findings from this partial record" : "Findings")
        if !assessment.isCityOnly {
            Group {
                if assessment.basisFindings.isEmpty {
                    Text(assessment.state == .graded ? "No open findings" : "No findings in the checks that were assessed.")
                        .font(.hhSubheadline)
                        .foregroundStyle(.inkSecondary)
                } else {
                    rows(assessment.basisFindings)
                }
            }
            .card()
        }
        ForEach(groups, id: \.inspection.id) { group in
            Text(group.inspection.groupTitle)
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
                .padding(.horizontal, Design.Space.xxs)
                .padding(.top, Design.Space.xs)
                .accessibilityAddTraits(.isHeader)
            rows(group.findings).card()
        }
    }

    /// Newer inspections with findings, then older inspections that still hold an open critical finding.
    private var groups: [(inspection: Inspection, findings: [Finding])] {
        let newer = assessment.later.filter { !$0.findings.isEmpty }.map { ($0, assessment.ordered($0.findings)) }
        let shownIDs = Set(newer.map(\.0.id) + [assessment.anchor?.id].compactMap { $0 })
        let carried = Dictionary(grouping: assessment.openCriticals.filter { !shownIDs.contains($0.inspection.id) }, by: \.inspection.id)
            .values
            .map { ($0[0].inspection, $0.map(\.finding)) }
            .sorted { Inspection.newestFirst($0.0, $1.0) }
        return (newer + carried).map { (inspection: $0.0, findings: $0.1) }
    }

    private func rows(_ findings: [Finding]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(findings.enumerated()), id: \.element.id) { index, finding in
                if index > 0 { Divider().overlay(.hairline) }
                FindingRow(buildingID: assessment.id, finding: finding)
            }
        }
    }
}

/// S4 section 9: every inspection, newest first, with each past grade kept visible.
struct InspectionHistoryCard: View {
    let assessment: BuildingAssessment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(assessment.inspectionResults.enumerated()), id: \.element.inspection.id) { index, entry in
                if index > 0 { Divider().overlay(.hairline) }
                VStack(alignment: .leading, spacing: Design.Space.xs) {
                    header(entry.inspection, result: entry.result)
                    if entry.inspection.basis.isCity {
                        ForEach(entry.inspection.findings) { finding in
                            FindingRow(buildingID: assessment.id, finding: finding)
                                .padding(.leading, Design.Size.badgeHistory + Design.Space.s)
                        }
                    }
                }
                .padding(.vertical, Design.Space.s)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("building.history.\(entry.inspection.id)")
            }
        }
        .card(padding: Design.Space.m)
    }

    private func header(_ inspection: Inspection, result: InspectionResult) -> some View {
        HStack(alignment: .top, spacing: Design.Space.s) {
            Group {
                if case .graded(let grade, _) = result {
                    GradeBadge(mark: .grade(grade), size: Design.Size.badgeHistory, accessibilityLabel: "Grade \(grade.rawValue)")
                } else {
                    Image(systemName: "calendar")
                        .font(.hhBody)
                        .foregroundStyle(.inkSecondary)
                }
            }
            .frame(width: Design.Size.badgeHistory)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text(inspection.basis.kindName)
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                Text(DisplayFormat.day(inspection.inspectedOn))
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
                HStack(spacing: Design.Space.xs) {
                    Text(result.text)
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                        .accessibilityLabel(result.accessibilityText)
                    if assessment.state == .graded, inspection.id == assessment.basis?.id {
                        Text("Current grade")
                            .font(.hhCaption.weight(.semibold))
                            .foregroundStyle(.ink)
                            .padding(.horizontal, Design.Space.xs)
                            .padding(.vertical, Design.Space.xxs)
                            .background(.neutralFill, in: .capsule)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
