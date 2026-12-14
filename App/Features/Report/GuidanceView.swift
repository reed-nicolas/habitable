import SwiftUI

/// R2 What to do first: urgency and guidance, then the landlord letter, then when to report.
struct GuidanceView: View {
    let problemID: String
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow

    var body: some View {
        if let problem = model.catalog.problem(problemID), let tier = model.catalog.tier(problem.tier) {
            content(problem: problem, tier: tier)
        } else {
            ContentUnavailableView("Problem not found", systemImage: "questionmark")
        }
    }

    private func content(problem: ReportProblem, tier: UrgencyTier) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.Space.xl) {
                UrgencyCard(problem: problem, tier: tier)
                tellLandlord
                whenToReport
                askCity
            }
            .padding(Design.Space.m)
            .frame(maxWidth: Design.Size.readingWidth)
            .frame(maxWidth: .infinity)
        }
        .background(.groupedBackground)
        .safeAreaBar(edge: .bottom) { continueBar(isEmergency: tier.id == .emergency) }
        .navigationTitle(problem.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationSubtitle(flow.draft.building.map(model.catalog.placeLine) ?? "")
        .reportFlowCancel()
        .onAppear { flow.selectProblem(problem.id) }
    }

    private var tellLandlord: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            SectionHeader("Tell your landlord first")
            Text("Tell your landlord or manager first, then follow up in writing and keep a copy.")
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
            SecondaryButton("Write a letter to your landlord", systemImage: "doc.text") {
                flow.path.append(ReportFlow.Step.form(.letter))
            }
            .accessibilityIdentifier("report.writeLetter")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report.tellLandlord")
    }

    private var whenToReport: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            SectionHeader("When to report")
            Text("Report it if your landlord refused to fix a serious problem, didn't respond, or you want it on record.")
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report.whenToReport")
    }

    private var askCity: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            SectionHeader("Ask the City to inspect")
            Text("If your landlord doesn't fix a housing code problem, you can ask the City for an inspection. You don't need to send a report here first.")
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
            SecondaryButton("Prepare a City inspection request", systemImage: "checklist") {
                flow.path.append(ReportFlow.Step.form(.city))
            }
            .accessibilityIdentifier("report.guidanceCityRequest")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report.askCity")
    }

    private func continueBar(isEmergency: Bool) -> some View {
        PrimaryButton(isEmergency ? "I'm safe now. Continue to report" : "Continue to report") {
            flow.path.append(ReportFlow.Step.form(.report))
        }
        .accessibilityIdentifier(isEmergency ? "report.safeContinue" : "report.continue")
        .padding(.horizontal, Design.Space.m)
        .padding(.bottom, Design.Space.xs)
        .frame(maxWidth: Design.Size.readingWidth)
    }
}

/// The urgency, the problem's guidance, the emergency steps and the explainer link, in one card.
private struct UrgencyCard: View {
    let problem: ReportProblem
    let tier: UrgencyTier
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            TierHeadline(tier: tier)
            Text(tier.intro)
                .font(.hhSubheadline)
                .foregroundStyle(.inkSecondary)
            if tier.id == .emergency {
                TierSteps(tier: tier)
                CallButton(number: "911", title: "Call 911", fillsWidth: true)
                    .accessibilityIdentifier("report.call911")
                if let phone = model.catalog.gasPhone(for: problem) {
                    Link(destination: URL(string: "tel:\(phone.number)")!) {
                        Label("\(phone.label), \(phone.display)", systemImage: "phone")
                            .font(.hhHeadline)
                            .frame(maxWidth: .infinity, minHeight: Design.Size.prominentButtonHeight)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .accessibilityIdentifier("report.callPGE")
                }
            }
            Divider()
            GuidanceLines(problem: problem)
            if let explainer = problem.explainerId.flatMap(model.catalog.explainer) {
                Divider()
                NavigationLink(value: AppRoute.explainer(id: explainer.id)) {
                    HStack {
                        ExplainerLabel(explainer: explainer)
                        Spacer()
                        Chevron()
                    }
                    .frame(minHeight: Design.Size.minHit)
                    .contentShape(.rect)
                }
            }
        }
        .card()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report.guidance")
    }
}

/// The problem's guidance lines, the first one bold.
private struct GuidanceLines: View {
    let problem: ReportProblem

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            ForEach(Array(problem.guidance.enumerated()), id: \.offset) { index, line in
                Text(line)
                    .font(index == 0 ? .hhBody.weight(.semibold) : .hhBody)
                    .foregroundStyle(.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

/// The tier's numbered steps.
private struct TierSteps: View {
    let tier: UrgencyTier

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            ForEach(Array(tier.steps.enumerated()), id: \.offset) { index, step in
                NumberedStep(number: index + 1, text: step)
            }
        }
    }
}

private struct ExplainerLabel: View {
    let explainer: HealthExplainer

    var body: some View {
        Label("Read more: \(explainer.title)", systemImage: "heart.text.square")
            .font(.hhHeadline)
    }
}

private extension Catalog {
    /// PG&E's gas line, shown only for a gas smell.
    func gasPhone(for problem: ReportProblem) -> Resource.Phone? {
        problem.id == "gasSmell" ? resource("pge-gas")?.phones.first : nil
    }
}
