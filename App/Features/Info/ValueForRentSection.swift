import SwiftUI

/// S9 Value for rent, a section of S8.
struct ValueForRentSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        InfoBlock("Value for rent", headingID: "ratings.valueSection") {
            Text("Value for rent compares the building's median rent per bedroom for one unit type with the neighborhood median for the same unit type, both from leases signed in the same 12 months, then weighs that against the grade.")
            Text("Below area: 90% or less of comparable rents. Typical: above 90% and up to 110%. Above area: more than 110%.")
            ValueMatrix(config: model.catalog.valueForRent)
                .card()
                .accessibilityIdentifier("value.matrix")
            Text("We don't show a label when there's an unresolved critical finding, when there's no full grade, or when rent data is missing, too thin (fewer than 3 building rents or 15 comparable rents), or more than 12 months old. Buildings that haven't been inspected show rent only.")
            Text("The Rent Board's public lookup shows recorded coverage, starting rents, and tenancy dates for registered units, and its records can be incomplete or out of date.")
            DisclosureGroup {
                VStack(alignment: .leading, spacing: Design.Space.s) {
                    Text("When a rent-controlled unit becomes vacant, California law generally lets the owner set a new starting rent for the next tenant, even in Berkeley. There are exceptions. The owner may not be able to reset the rent if a government agency cited a serious health, safety, fire, or building violation in an inspection report at least 60 days before the vacancy, the violation stayed uncorrected for at least 60 days, and it was still uncorrected when the tenant left. Violations caused by a disaster don't count, and the agency can extend the time allowed to correct it. Other rules apply if the owner ended the tenancy or an original tenant still lives there, so talk to a Rent Board counselor about your situation.")
                        .fixedSize(horizontal: false, vertical: true)
                    RentBoardCallLink(id: "value.rentBoardCall")
                }
                .padding(.top, Design.Space.xs)
            } label: {
                Text("Why a good grade shouldn't mean higher rent")
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("value.vacancyDisclosure")
            }
            .card()
        }
    }
}

private struct ValueMatrix: View {
    let config: ValueConfig
    private let buckets: [(bucket: ValueBucket, title: String)] = [
        (.below, "Below area"), (.typical, "Typical"), (.above, "Above area"),
    ]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            stacked
        } else {
            grid
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: Design.Space.m) {
            ForEach(Grade.allCases, id: \.self) { grade in
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    GradeBadge(mark: .grade(grade), size: Design.Size.badgeHistory, accessibilityLabel: "Grade \(grade.rawValue)")
                    ForEach(buckets, id: \.bucket) { column in
                        Text("\(column.title): \(config.label(grade: grade, bucket: column.bucket).text)")
                            .font(.hhSubheadline)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var grid: some View {
        Grid(alignment: .leading, horizontalSpacing: Design.Space.s, verticalSpacing: Design.Space.s) {
            GridRow {
                Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                ForEach(buckets, id: \.bucket) { column in
                    Text(column.title)
                        .font(.hhFootnote.weight(.semibold))
                        .foregroundStyle(.inkSecondary)
                }
            }
            ForEach(Grade.allCases, id: \.self) { grade in
                GridRow(alignment: .center) {
                    GradeBadge(mark: .grade(grade), size: Design.Size.badgeHistory, accessibilityLabel: "Grade \(grade.rawValue)")
                    ForEach(buckets, id: \.bucket) { column in
                        Text(config.label(grade: grade, bucket: column.bucket).text)
                            .font(.hhSubheadline)
                            .accessibilityLabel("\(column.title): \(config.label(grade: grade, bucket: column.bucket).text)")
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
