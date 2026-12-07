import SwiftUI

/// R1 What's wrong?: the emergency banner first, then the problems by group.
struct ProblemListView: View {
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow

    var body: some View {
        let catalog = model.catalog
        List {
            Section {
                EmergencyBanner()
                    .listRowBackground(Color.criticalTint)
            } footer: {
                SectionHeader("What's wrong?")
                    .padding(.top, Design.Space.l)
                    .padding(.leading, -Design.Space.xxs)
            }

            ForEach(catalog.problemGroups) { group in
                Section(group.title) {
                    ForEach(catalog.reportProblems.filter { $0.groupId == group.id }) { problem in
                        NavigationLink(value: ReportFlow.Step.guidance(problemID: problem.id)) {
                            ProblemRow(problem: problem, tier: catalog.tier(problem.tier))
                        }
                        .accessibilityIdentifier("report.problem.\(problem.id)")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Report a problem")
        .navigationBarTitleDisplayMode(.inline)
        .navigationSubtitle(flow.draft.building.map(catalog.placeLine) ?? "")
        .reportFlowCancel()
    }
}

private struct ProblemRow: View {
    let problem: ReportProblem
    let tier: UrgencyTier?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Design.Space.xs))
            : AnyLayout(HStackLayout(spacing: Design.Space.s))
        layout {
            title
                .frame(maxWidth: .infinity, alignment: .leading)
            badge
        }
        .accessibilityElement(children: .combine)
    }

    private var title: some View {
        Label {
            Text(problem.title)
                .font(.hhBody)
                .foregroundStyle(.ink)
        } icon: {
            Image(systemName: problem.issueCategory.symbolName)
                .foregroundStyle(.inkSecondary)
        }
    }

    @ViewBuilder private var badge: some View {
        if let tier {
            UrgencyBadge(tier: tier)
        }
    }
}
