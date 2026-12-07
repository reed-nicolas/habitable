import SwiftUI

/// S5 Inspection finding detail: plain language and health first, then the record.
struct FindingView: View {
    let buildingID: String
    let findingID: String
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if let assessment = model.assessment(for: buildingID),
               let found = assessment.building.finding(findingID) {
                content(found.finding, inspection: found.inspection, assessment: assessment)
            }
        }
        .navigationTitle("Finding")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ finding: Finding, inspection: Inspection, assessment: BuildingAssessment) -> some View {
        let explainer = finding.explainerId.flatMap(model.catalog.explainer)
        let categoryName = model.catalog.grading.category(finding.category).name
        return List {
            Section {
                VStack(alignment: .leading, spacing: Design.Space.xs) {
                    Text(finding.title)
                        .font(.hhHeadline)
                        .foregroundStyle(.ink)
                        .accessibilityIdentifier("finding.title")
                    Label(finding.fullStatus, systemImage: statusSymbol(finding))
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                        .accessibilityIdentifier("finding.status")
                    Text(categoryName)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                    Text(finding.location)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                }
                .padding(.vertical, Design.Space.xxs)
            }

            Section {
                Text(finding.healthImpact)
                if let explainer {
                    NavigationLink("Read more: \(explainer.title)", value: AppRoute.explainer(id: explainer.id))
                        .foregroundStyle(.accent)
                        .accessibilityIdentifier("finding.explainerLink")
                }
            } header: {
                SectionHeader("What it means for your health")
            }

            if let climateLink = explainer?.climateLink {
                Section {
                    Text(climateLink)
                } header: {
                    SectionHeader("Climate connection")
                }
            }

            Section {
                Text(finding.recordText)
                LabeledContent("Record", value: inspection.basis.kindName)
                LabeledContent("Reference", value: inspection.recordRef)
                LabeledContent("Observed", value: DisplayFormat.day(finding.observedOn))
                if let code = finding.codeLine {
                    LabeledContent("Code", value: code)
                }
            } header: {
                SectionHeader("What the record says")
            }
            .accessibilityIdentifier("finding.record")

            if let effect = gradeEffect(finding, inspection: inspection, assessment: assessment, categoryName: categoryName) {
                Section {
                    Text(effect)
                } header: {
                    SectionHeader("Does this change the grade?")
                }
            }
        }
        .listStyle(.insetGrouped)
        .frame(maxWidth: Design.Size.readingWidth)
        .frame(maxWidth: .infinity)
        .background(.groupedBackground)
        .scrollContentBackground(.hidden)
    }

    private func statusSymbol(_ finding: Finding) -> String {
        switch finding.status {
        case .open: "circle"
        case .correctedVerified: "checkmark.circle"
        case .ownerReportsFixed: "clock"
        }
    }

    /// Screen spec S5, "Does this change the grade?", by grade state and by the finding's inspection relative to the grade (data spec 7.4).
    private func gradeEffect(_ finding: Finding, inspection: Inspection, assessment: BuildingAssessment, categoryName: String) -> String? {
        let isCritical = finding.severity == .critical
        let isOpenCritical = isCritical && !finding.isResolved
        let cityLead = "This finding is from a City inspection, which checks the housing code. It doesn't change the grade."
        guard assessment.state == .graded, let anchor = assessment.anchor else {
            if isCritical { return "This is a critical finding. It shows on the grade card until a fix is verified." }
            return inspection.basis.isCity ? cityLead : nil
        }
        if assessment.later.contains(where: { $0.id == inspection.id }) {
            if inspection.basis.isCity {
                let base = cityLead + " It shows beside the grade until the next full inspection."
                return isOpenCritical
                    ? base + " Because it's critical, it stays under the grade, even after the next full inspection, until an inspection verifies the fix. Until then, value for rent is withheld."
                    : base
            }
            return isCritical ? "This is a critical finding. It shows on the grade card until a fix is verified." : nil
        }
        if inspection.id != anchor.id {
            let base = "This finding is from an earlier inspection. The current grade comes from the \(DisplayFormat.month(anchor.inspectedOn.yearMonth)) inspection."
            return isOpenCritical
                ? base + " Because it's critical, it stays under the grade until an inspection verifies the fix. Until then, value for rent is withheld."
                : base
        }
        switch finding.severity {
        case .critical where assessment.capped:
            return "This is a critical finding. It capped the grade at C. The grade stays as issued until the next full inspection, even after a verified fix."
        case .critical:
            return "This is a critical finding. The grade stays as issued until the next full inspection, even after a verified fix."
        case .readiness:
            return "This is a readiness check. It lowered the Smoke and heat readiness score but never caps the grade."
        case .standard:
            return "This finding lowered the \(categoryName) score. Fixes show beside the grade. The next full inspection sets a new grade."
        }
    }
}
