import SwiftUI

/// S7 Compare, a sheet: 2 or 3 buildings side by side, with no winner styling.
struct CompareView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                let items = model.compareSelection.compactMap(model.assessment(for:))
                if items.count < 2 {
                    ContentUnavailableView {
                        Label("Add another building", systemImage: "square.split.2x1")
                    } description: {
                        Text("Compare works with 2 or 3 buildings.")
                    } actions: {
                        Button("Done") { dismiss() }
                    }
                } else {
                    CompareTable(items: items, path: $path)
                }
            }
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                        .accessibilityIdentifier("compare.done")
                }
            }
            .appRouteDestinations()
        }
        .presentationDetents([.large])
        .presentationSizing(.page)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("compare.sheet")
    }
}

/// The attribute rows of screen spec S7, in order.
private enum CompareAttribute: Hashable {
    case grade, inspected, coverage, value, rent, readiness, topFinding, rentControl
    case category(CategoryID)

    var identifier: String {
        switch self {
        case .grade: "compare.row.grade"
        case .inspected: "compare.row.inspected"
        case .coverage: "compare.row.coverage"
        case .value: "compare.row.value"
        case .rent: "compare.row.rent"
        case .readiness: "compare.row.readiness"
        case .topFinding: "compare.row.topFinding"
        case .rentControl: "compare.row.rentControl"
        case .category(let id): "compare.row.\(id.rawValue)"
        }
    }
}

private struct CompareTable: View {
    let items: [BuildingAssessment]
    @Binding var path: [AppRoute]
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var width: CGFloat = 0

    private static let minColumnWidth: CGFloat = 110
    private let summary: [CompareAttribute] = [.grade, .inspected, .coverage, .value, .rent, .readiness, .topFinding, .rentControl]

    /// Each column's width inside the card: the sheet width less the outer margins, card insets and column gaps.
    private var columnWidth: CGFloat {
        let gaps = CGFloat(items.count - 1) * Design.Space.s
        return (width - 4 * Design.Space.m - gaps) / CGFloat(items.count)
    }

    private var usesColumns: Bool {
        !dynamicTypeSize.isAccessibilitySize && columnWidth >= Self.minColumnWidth
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.Space.s) {
                if usesColumns {
                    rowsCard(summary)
                    CardSectionHeader("Category scores")
                    rowsCard(model.catalog.grading.categories.map { .category($0.id) })
                } else {
                    ForEach(items) { item in
                        stackedSection(item)
                    }
                }
            }
            .padding(.horizontal, Design.Space.m)
            .padding(.bottom, Design.Space.l)
            .frame(maxWidth: Design.Size.compareWidth)
            .frame(maxWidth: .infinity)
        }
        .background(.groupedBackground)
        .onGeometryChange(for: CGFloat.self) { min($0.size.width, Design.Size.compareWidth) } action: { width = $0 }
        .safeAreaBar(edge: .top) {
            if usesColumns {
                headers
            }
        }
    }

    private var headers: some View {
        HStack(alignment: .top, spacing: Design.Space.s) {
            ForEach(items) { item in
                ColumnHeader(assessment: item) { path.append(.building(id: item.id)) }
                    .frame(width: columnWidth)
            }
        }
        .padding(.horizontal, Design.Space.m + Design.Space.m)
        .padding(.vertical, Design.Space.xs)
        .frame(maxWidth: Design.Size.compareWidth)
        .frame(maxWidth: .infinity)
    }

    private func rowsCard(_ attributes: [CompareAttribute]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(attributes.enumerated()), id: \.element) { index, attribute in
                if index > 0 { Divider().overlay(.hairline) }
                VStack(alignment: .leading, spacing: Design.Space.xs) {
                    rowLabel(attribute)
                    HStack(alignment: .top, spacing: Design.Space.s) {
                        ForEach(items) { item in
                            CompareCell(attribute: attribute, assessment: item, grading: model.catalog.grading)
                                .accessibilityLabel { label in
                                    Text(item.building.name)
                                    label
                                }
                                .frame(width: columnWidth, alignment: .topLeading)
                        }
                    }
                }
                .padding(.vertical, Design.Space.s)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(attribute.identifier)
            }
        }
        .card(padding: Design.Space.m)
    }

    @ViewBuilder private func rowLabel(_ attribute: CompareAttribute) -> some View {
        HStack {
            Text(label(attribute))
                .font(.hhSubheadline)
                .foregroundStyle(.inkSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if attribute == .readiness {
                Menu {
                    Button("Wildfire smoke indoors") { path.append(.explainer(id: "wildfire-smoke")) }
                    Button("Extreme heat") { path.append(.explainer(id: "extreme-heat")) }
                } label: {
                    Label("About climate readiness", systemImage: "info.circle")
                        .labelStyle(.iconOnly)
                        .foregroundStyle(.accent)
                        .frame(width: Design.Size.minHit, height: Design.Size.minHit)
                }
            }
        }
    }

    private func label(_ attribute: CompareAttribute) -> String {
        switch attribute {
        case .grade: "Grade"
        case .inspected: "Inspected"
        case .coverage: "Coverage"
        case .value: "Value for rent"
        case .rent: "Rent"
        case .readiness: "Climate readiness"
        case .topFinding: "Top finding"
        case .rentControl: "Rent control"
        case .category(let id): model.catalog.grading.category(id).name
        }
    }

    /// Narrow widths and accessibility sizes: one section per building.
    private func stackedSection(_ item: BuildingAssessment) -> some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            ColumnHeader(assessment: item) { path.append(.building(id: item.id)) }
                .padding(.top, Design.Space.s)
            VStack(alignment: .leading, spacing: 0) {
                let attributes = summary + model.catalog.grading.categories.map { CompareAttribute.category($0.id) }
                ForEach(Array(attributes.enumerated()), id: \.element) { index, attribute in
                    if index > 0 { Divider().overlay(.hairline) }
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        rowLabel(attribute)
                        CompareCell(attribute: attribute, assessment: item, grading: model.catalog.grading)
                    }
                    .padding(.vertical, Design.Space.s)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(attribute.identifier)
                }
            }
            .card(padding: Design.Space.m)
        }
    }
}

/// Small badge, name and street; the name opens the building in this sheet.
private struct ColumnHeader: View {
    let assessment: BuildingAssessment
    let open: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xxs) {
            HStack(alignment: .top) {
                GradeBadge(assessment, size: Design.Size.badgeInline)
                Spacer()
                Button("Remove", systemImage: "xmark.circle.fill") {
                    model.toggleCompare(assessment.id)
                }
                .labelStyle(.iconOnly)
                .font(.title3)
                .foregroundStyle(.inkSecondary)
                .frame(width: Design.Size.minHit, height: Design.Size.minHit)
                .accessibilityLabel("Remove \(assessment.building.name)")
                .accessibilityIdentifier("compare.remove.\(assessment.id)")
            }
            Button(action: open) {
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text(assessment.building.name)
                        .font(.hhHeadline)
                        .foregroundStyle(.ink)
                    Text(assessment.streetLine)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("compare.column.\(assessment.id)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CompareCell: View {
    let attribute: CompareAttribute
    let assessment: BuildingAssessment
    let grading: Grading

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xxs) {
            switch attribute {
            case .grade:
                primary(assessment.compareGrade)
                    .accessibilityLabel(assessment.badgeAccessibilityLabel)
                if let critical = assessment.criticalLine {
                    Label {
                        Text(critical).foregroundStyle(.statusCritical)
                    } icon: {
                        CriticalGlyph()
                    }
                    .labelStyle(.tight)
                    .font(.hhFootnote.weight(.semibold))
                }
            case .inspected:
                if let anchor = assessment.anchor {
                    primary(DisplayFormat.month(anchor.inspectedOn.yearMonth))
                    secondary(anchor.basis.kindName)
                } else if let basis = assessment.basis {
                    primary(DisplayFormat.month(basis.inspectedOn.yearMonth))
                    secondary("\(basis.basis.kindName), no Commission grade")
                } else {
                    primary("No full inspection")
                }
            case .coverage:
                primary(assessment.scopeLine ?? "No inspection scope")
            case .value:
                let value = assessment.compareValue
                Text("**\(value.label)** · \(value.detail)")
                    .font(.hhBody)
                    .foregroundStyle(.ink)
            case .rent:
                if let rent = assessment.primaryRent, let rentLine = rent.rentLine {
                    primary(rentLine)
                    secondary(rent.asOfLine)
                } else {
                    primary("Rent not available")
                }
            case .readiness:
                if let readiness = assessment.basis?.climateReadiness, assessment.state != .notInspected {
                    primary("Smoke: \(readiness.smoke.text)")
                    primary("Heat: \(readiness.heat.text)")
                } else {
                    primary(assessment.readinessLine)
                }
            case .topFinding:
                if assessment.state == .notInspected {
                    primary(assessment.stateText)
                } else {
                    primary(assessment.topFinding?.finding.title ?? "No open findings")
                    if let source = assessment.topFindingSource {
                        secondary(source)
                    }
                }
            case .rentControl:
                primary(assessment.building.rentControl.name)
            case .category(let id):
                let value = assessment.categoryValue(grading.category(id), grading: grading)
                primary(value.text)
                    .accessibilityLabel(value.accessibility)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func primary(_ text: String) -> some View {
        Text(text).font(.hhBody).foregroundStyle(.ink)
    }

    private func secondary(_ text: String) -> some View {
        Text(text).font(.hhSubheadline).foregroundStyle(.inkSecondary)
    }
}
