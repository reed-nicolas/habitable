import SwiftUI

/// S4 Building: the dated grade with provenance, value for rent, one Report button, then the record.
struct BuildingView: View {
    let buildingID: String
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        if let assessment = model.assessment(for: buildingID) {
            ScrollView {
                VStack(alignment: .leading, spacing: Design.Space.s) {
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text(assessment.building.name)
                            .font(sizeClass == .regular ? .hhLargeTitle : .hhTitle)
                            .foregroundStyle(.ink)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("building.title")
                        Text(assessment.streetLine)
                            .font(.hhSubheadline)
                            .foregroundStyle(.inkSecondary)
                    }
                    .padding(.horizontal, Design.Space.xxs)
                    GradeCard(assessment: assessment)
                    ValueCard(assessment: assessment)
                    PrimaryButton("Report a problem here", systemImage: "exclamationmark.bubble") {
                        model.present(.reportFlow(prefillBuildingID: buildingID))
                    }
                    .accessibilityIdentifier("building.report")
                    ReadinessCard(assessment: assessment)
                    if assessment.state != .notInspected {
                        CardSectionHeader(title: "Category scores") {
                            if let basis = assessment.basis {
                                Text("\(DisplayFormat.month(basis.inspectedOn.yearMonth)) inspection")
                                    .font(.hhFootnote)
                                    .foregroundStyle(.inkSecondary)
                            }
                        }
                        CategoriesCard(assessment: assessment, grading: model.catalog.grading)
                        FindingsSection(assessment: assessment)
                    }
                    StudentHistorySection(assessment: assessment)
                    if !assessment.building.inspections.isEmpty {
                        CardSectionHeader("Inspection history")
                        InspectionHistoryCard(assessment: assessment)
                    }
                    CardSectionHeader("Building details")
                    BuildingDetails(assessment: assessment)
                    FooterLinks(building: assessment.building)
                }
                .padding(.horizontal, Design.Space.m)
                .padding(.bottom, Design.Space.l)
                .frame(maxWidth: Design.Size.detailWidth)
                .frame(maxWidth: .infinity)
            }
            .background(.groupedBackground)
            .navigationTitle(assessment.building.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbar { BuildingToolbar(assessment: assessment) }
        } else {
            ContentUnavailableView("Choose a building", systemImage: "building.2")
        }
    }
}

private struct BuildingToolbar: ToolbarContent {
    let assessment: BuildingAssessment
    @Environment(AppModel.self) private var model

    var body: some ToolbarContent {
        let isFavorite = model.isFavorite(assessment.id)
        let isComparing = model.isComparing(assessment.id)
        ToolbarItemGroup(placement: .primaryAction) {
            Button(isFavorite ? "Remove from favorites" : "Add to favorites",
                   systemImage: isFavorite ? "heart.fill" : "heart") {
                model.toggleFavorite(assessment.id)
            }
            .tint(.accent)
            .sensoryFeedback(.success, trigger: isFavorite)
            .accessibilityIdentifier("building.favorite")

            Button(isComparing ? "Added to compare" : "Compare", systemImage: "plus.square.on.square") {
                model.toggleCompare(assessment.id)
            }
            .symbolVariant(isComparing ? .fill : .none)
            .disabled(model.compareIsFull(excluding: assessment.id))
            .accessibilityIdentifier("building.compare")

            ShareLink(item: shareText) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .accessibilityIdentifier("building.share")
        }
    }

    private var shareText: String {
        let grade = assessment.displayedScore.map { "\(assessment.stateText), \($0)/100" } ?? assessment.stateText
        return [assessment.building.name, assessment.streetLine, grade, assessment.basisLine].compactMap { $0 }.joined(separator: "\n")
    }
}

/// S4 section 10.
private struct BuildingDetails: View {
    let assessment: BuildingAssessment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            let lines = [assessment.builtLine, "\(assessment.building.unitsTotal) units", assessment.unitTypesLine]
            ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                if index > 0 { Divider().overlay(.hairline) }
                Text(line)
                    .font(.hhSubheadline)
                    .foregroundStyle(.ink)
                    .frame(maxWidth: .infinity, minHeight: Design.Size.minHit, alignment: .leading)
            }
        }
        .padding(.horizontal, Design.Space.m)
        .padding(.vertical, Design.Space.xxs)
        .background(.surface, in: .rect(cornerRadius: Design.Radius.card))
    }
}

/// S4 section 11: For landlords and the record-correction email.
private struct FooterLinks: View {
    let building: Building
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @State private var showsNoMail = false

    var body: some View {
        VStack(spacing: Design.Space.xxs) {
            NavigationLink("Own or manage this building?", value: AppRoute.landlords(buildingID: building.id))
                .frame(minHeight: Design.Size.minHit)
                .accessibilityIdentifier("building.landlords")
            if let url = model.catalog.contact.mailURL(for: "recordCorrection", building: building) {
                Button("Report a mistake in this record") {
                    openURL(url) { accepted in showsNoMail = !accepted }
                }
                .frame(minHeight: Design.Size.minHit)
                .accessibilityIdentifier("building.recordCorrection")
            }
        }
        .font(.hhFootnote.weight(.semibold))
        .foregroundStyle(.accent)
        .frame(maxWidth: .infinity)
        .padding(.top, Design.Space.m)
        .mailFallbackAlert(isPresented: $showsNoMail, address: model.catalog.contact.email)
    }
}
