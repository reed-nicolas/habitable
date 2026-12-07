import SwiftUI

/// S13 Health explainer detail, or the list of all explainers for `AppRoute.allExplainersID`.
struct ExplainerView: View {
    let explainerID: String

    var body: some View {
        if explainerID == AppRoute.allExplainersID {
            ExplainerList()
        } else {
            ExplainerDetail(explainerID: explainerID)
        }
    }
}

private struct ExplainerList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        List(model.catalog.healthExplainers) { explainer in
            NavigationLink(value: AppRoute.explainer(id: explainer.id)) {
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text(explainer.title)
                        .font(.hhHeadline)
                    Text(explainer.summary.firstSentence)
                        .font(.hhSubheadline)
                        .foregroundStyle(.inkSecondary)
                }
                .padding(.vertical, Design.Space.xxs)
            }
            .accessibilityIdentifier("explainers.row.\(explainer.id)")
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .readableColumn()
        .navigationTitle("Health risks at home")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ExplainerDetail: View {
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var reportFlow: ReportFlow?
    @Environment(\.dismiss) private var dismiss
    let explainerID: String

    var body: some View {
        if let explainer = model.catalog.explainer(explainerID) {
            ScrollView {
                VStack(alignment: .leading, spacing: Design.Space.l) {
                    Text(explainer.summary)
                        .font(.hhBody)
                    InfoBlock("What to do") {
                        Text(explainer.whatToDo)
                    }
                    if let climateLink = explainer.climateLink {
                        InfoBlock("Climate connection") {
                            Text(climateLink)
                        }
                    }
                    VStack(alignment: .leading, spacing: Design.Space.s) {
                        Button {
                            // Inside the report flow, going back keeps the draft (screen spec S16).
                            if reportFlow == nil {
                                model.present(.reportFlow(prefillBuildingID: nil))
                            } else {
                                dismiss()
                            }
                        } label: {
                            Label("Report a problem", systemImage: "exclamationmark.bubble")
                                .font(.hhHeadline)
                                .frame(maxWidth: .infinity, minHeight: Design.Size.minHit)
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .accessibilityIdentifier("explainer.report")
                        InfoLinkRow(title: "Who to contact", systemImage: "phone", route: .resources, id: "explainer.resources")
                            .card()
                    }
                }
                .padding(Design.Space.m)
                .frame(maxWidth: Design.Size.readingWidth, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(.groupedBackground)
            .navigationTitle(explainer.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(explainer.title)
                        .font(.hhNavigationTitle)
                        .lineLimit(1)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("explainer.title")
                }
            }
        } else {
            ContentUnavailableView("Health risks at home", systemImage: "heart.text.square")
        }
    }
}

private extension String {
    /// The text up to and including the first period followed by a space.
    var firstSentence: String {
        guard let end = range(of: ". ") else { return self }
        return String(self[..<end.lowerBound]) + "."
    }
}
