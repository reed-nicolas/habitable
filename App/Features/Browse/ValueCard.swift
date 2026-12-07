import SwiftUI

/// S4 section 3: value for rent, the rent line and rent control. Neutral, never grade-coloured.
struct ValueCard: View {
    let assessment: BuildingAssessment
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            VStack(alignment: .leading, spacing: Design.Space.s) {
                valueLabel
                if let comparison = assessment.rentComparison, assessment.value.isRated {
                    Text(comparison.line)
                        .font(.hhSubheadline)
                        .foregroundStyle(.ink)
                }
                rent
                if assessment.value == .rentOnly {
                    Text(assessment.value.text)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                }
                NavigationLink("How value for rent works", value: AppRoute.ratings(section: .value))
                    .font(.hhFootnote.weight(.semibold))
                    .foregroundStyle(.accent)
                    .frame(minHeight: Design.Size.minHit)
                if assessment.building.pricedRents.count > 1 {
                    UnitTypeDisclosure(assessment: assessment)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("building.value")
            Divider().overlay(.hairline)
            RentControlLine(rentControl: assessment.building.rentControl, rentBoardURL: model.catalog.source(30)?.links.first?.url)
        }
        .card()
    }

    @ViewBuilder private var valueLabel: some View {
        if assessment.value.isRated {
            Label(assessment.value.text, systemImage: "banknote")
                .font(.hhSubheadline.weight(.semibold))
                .foregroundStyle(.ink)
                .padding(.horizontal, Design.Space.s)
                .padding(.vertical, Design.Space.xs)
                .background(.neutralFill, in: .capsule)
        } else if assessment.value != .rentOnly {
            Label(assessment.value.text, systemImage: "banknote")
                .font(.hhBody.weight(.semibold))
                .foregroundStyle(.ink)
        }
    }

    @ViewBuilder private var rent: some View {
        VStack(alignment: .leading, spacing: Design.Space.xxs) {
            if let rent = assessment.primaryRent, let rentLine = rent.rentLine {
                Text(rentLine)
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                Text(rent.asOfLine)
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
            } else {
                Text("Rent not available")
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// "By unit type": each unit type's rent line and value label.
private struct UnitTypeDisclosure: View {
    let assessment: BuildingAssessment

    var body: some View {
        DisclosureGroup("By unit type") {
            VStack(alignment: .leading, spacing: Design.Space.s) {
                ForEach(assessment.building.pricedRents, id: \.unitType) { rent in
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        if let rentLine = rent.rentLine {
                            Text(rentLine)
                                .font(.hhSubheadline.weight(.semibold))
                                .foregroundStyle(.ink)
                        }
                        Text(assessment.value(for: rent.unitType).state.text)
                            .font(.hhFootnote)
                            .foregroundStyle(.inkSecondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, Design.Space.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.hhSubheadline)
        .tint(.ink)
    }
}

/// Data spec 7.10, with the Rent Board lookup link.
private struct RentControlLine: View {
    let rentControl: RentControl
    let rentBoardURL: URL?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Design.Space.s) {
            Image(systemName: "building.columns")
                .foregroundStyle(.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text("**Rent control:** \(rentControl.buildingName)")
                    .font(.hhBody)
                    .foregroundStyle(.ink)
                Text(rentControl.explanation)
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
                if let rentBoardURL {
                    Link("Check a unit with the Rent Board", destination: rentBoardURL)
                        .font(.hhFootnote.weight(.semibold))
                        .foregroundStyle(.accent)
                        .frame(minHeight: Design.Size.minHit)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("building.rentControl")
    }
}
