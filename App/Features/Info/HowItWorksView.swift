import SwiftUI

/// S8 How this works, with S9 and S12 embedded.
struct HowItWorksView: View {
    enum ScrollTarget {
        case value
    }

    let scrollTarget: ScrollTarget?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Design.Space.xl) {
                    ScreenHeader(title: "How this works")
                    GradeRulesSection()
                    ValueForRentSection()
                        .id(ScrollTarget.value)
                    WorkedExampleSection()
                    MoreSection()
                    SourcesSection()
                }
                .padding(.horizontal, Design.Space.m)
                .padding(.bottom, Design.Space.l)
                .frame(maxWidth: Design.Size.readingWidth)
                .frame(maxWidth: .infinity)
            }
            .background(.groupedBackground)
            .accessibilityIdentifier("ratings.scroll")
            .task {
                guard let scrollTarget else { return }
                proxy.scrollTo(scrollTarget, anchor: .top)
            }
        }
        .contentTitle("How this works")
    }
}

private struct GradeRulesSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xl) {
            InfoBlock("The health grade") {
                Text("The health grade covers conditions only. It's built from six categories, each scored from inspection checks: pass earns full credit, partial earns half, and fail earns none.")
                Grid(alignment: .leading, horizontalSpacing: Design.Space.s, verticalSpacing: Design.Space.s) {
                    ForEach(model.catalog.grading.categories) { category in
                        GridRow(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                                Text(category.name)
                                    .font(.hhHeadline)
                                Text(exampleLine(category))
                                    .font(.hhFootnote)
                                    .foregroundStyle(.inkSecondary)
                            }
                            Text("\(category.weight)")
                                .font(.hhHeadline)
                                .monospacedDigit()
                                .gridColumnAlignment(.trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .card()
                Text("A is 90 or above. B is 75 to under 90. C is under 75.")
            }
            InfoBlock("Climate readiness") {
                Text("Smoke and heat readiness checks ventilation, filtration or a clean-air room, shade, and a cool room or cooling plan. These are the app's own checks; California law directs state agencies to consider safe maximum indoor temperatures. It's part of the grade. Each building page also shows it in plain words, such as “Smoke: no filtration plan.”")
            }
            InfoBlock("Critical findings") {
                Text("Some findings are critical, such as a missing smoke alarm, exposed live wiring, no working heat, or substantial mold. A critical finding at the inspection that sets the grade caps it at C. The grade and the reason for the cap stay as issued until the next full inspection. A verified fix shows beside the grade. A critical finding from a City inspection or an earlier inspection doesn't change the grade; it shows under it until an inspection verifies the fix.")
                Text("Missing air conditioning or an air purifier is never critical on its own.")
            }
            InfoBlock("Two kinds of inspection", headingID: "ratings.inspectionKinds") {
                Text("Grades come only from Housing Commission inspections. An inspector hired by the Housing Commission scores every check in the six categories, in selected units and common areas, using the app's published checklist. An owner can also ask for one, shown as “Housing Commission inspection, owner requested.” When an inspection meets the grading rules, its grade replaces the old one right away. City inspections check the Berkeley Housing Code and never set a grade. Under its rental safety program, the City randomly inspects selected units, common areas, and the property exterior. It also inspects when a tenant asks it to check a problem. It investigates the reported conditions and may inspect other relevant areas. If it finds violations, it gives written notice, sets a correction deadline, and returns for a follow-up visit. If it finds none, it issues a Certificate of Compliance. City findings show beside the grade as official code findings, under “Since the last grade.”")
            }
            InfoBlock("When we don't give a grade") {
                VStack(alignment: .leading, spacing: Design.Space.s) {
                    GradeStateRow(mark: .grade(.a), label: "Grade A, B, or C", text: "Grade A, B, or C: a full Housing Commission inspection of units and common areas from the past 18 months that observed at least 80% of the weighted checks that apply, including every critical check that applies.")
                    Divider()
                    GradeStateRow(mark: .partial, label: "Partial inspection record", text: "Partial inspection record: less than 80% of applicable weighted checks observed, an applicable critical check not assessed, common areas not inspected, an inspection more than 18 months old, or only a City inspection on record.")
                    Divider()
                    GradeStateRow(mark: .notInspected, label: "Not yet inspected", text: "Not yet inspected: no Housing Commission or City inspection on record.")
                }
                .card()
                Text("An open critical finding always shows on the grade card, whatever the state, until an inspection verifies the fix.")
            }
            InfoBlock("When the Commission reinspects", headingID: "ratings.reinspection") {
                Text("The Housing Commission sends its inspector back for a new full inspection when, since the last grade, a building gets 3 or more reports in one category from at least 2 different units, 2 or more City inspections that find problems, or a City inspection that finds a critical problem. The building page then shows “Commission reinspection requested” with the date.")
                Text("Student reports never change the grade.")
                    .fontWeight(.bold)
            }
        }
    }
}

/// "Smoke alarms, carbon monoxide alarms, ..." as one sentence-case line.
private func exampleLine(_ category: GradingCategory) -> String {
    category.exampleChecks.enumerated()
        .map { $0.offset == 0 ? $0.element : $0.element.lowercasingFirstLetter }
        .joined(separator: ", ")
}

private struct GradeStateRow: View {
    let mark: GradeBadge.Mark
    let label: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: Design.Space.s) {
            GradeBadge(mark: mark, size: Design.Size.badgeHistory, accessibilityLabel: label)
                .accessibilityHidden(true)
            Text(text)
                .font(.hhSubheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct WorkedExampleSection: View {
    private let rows: [(category: String, result: String, points: String)] = [
        ("Safety", "6 of 6 passed", "30/30"),
        ("Mold and moisture", "3 passed, 1 failed", "15/20"),
        ("Pests", "4 of 4 passed", "15/15"),
        ("Energy and heating", "3 passed, 1 failed", "15/20"),
        ("Smoke and heat readiness", "1 passed, 2 partial, 1 failed", "5/10"),
        ("Water efficiency", "4 of 4 passed", "5/5"),
    ]

    var body: some View {
        InfoBlock("How Larkspur House is rated", headingID: "ratings.workedExample") {
            Grid(alignment: .leading, horizontalSpacing: Design.Space.s, verticalSpacing: Design.Space.s) {
                ForEach(rows, id: \.category) { row in
                    GridRow(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: Design.Space.xxs) {
                            Text(row.category)
                                .font(.hhHeadline)
                            Text(row.result)
                                .font(.hhFootnote)
                                .foregroundStyle(.inkSecondary)
                        }
                        Text(row.points)
                            .monospacedDigit()
                            .accessibilityLabel(row.points.replacing("/", with: " out of "))
                            .gridColumnAlignment(.trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
                Divider()
                GridRow(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text("Total")
                            .font(.hhHeadline)
                        Text("Grade B")
                            .font(.hhFootnote)
                            .foregroundStyle(.inkSecondary)
                    }
                    Text("85/100")
                        .font(.hhHeadline)
                        .monospacedDigit()
                        .accessibilityLabel("85 out of 100")
                }
                .accessibilityElement(children: .combine)
            }
            .card()
            Text("Smoke and heat readiness lost half its points: there's no filtration plan for smoke days, though a cool room is available.")
            Text("Its median rent for 2-bedroom units is $1,300 per bedroom. The Southside median for 2-bedroom units is $1,500 (Aug 2026), so it's 13% below. A B grade with below-area rent is Good value.")
            Text("If an inspector had found no working heat, that critical finding would cap the grade at C. A verified fix would show beside the grade, and the next full inspection would set a new grade.")
            NavigationLink(value: AppRoute.building(id: "larkspur-house")) {
                Text("Open Larkspur House")
                    .font(.hhHeadline)
                    .frame(maxWidth: .infinity, minHeight: Design.Size.minHit)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .accessibilityIdentifier("ratings.openExample")
        }
    }
}

private struct MoreSection: View {
    var body: some View {
        InfoBlock("More") {
            VStack(alignment: .leading, spacing: Design.Space.s) {
                InfoLinkRow(title: "What happens to your report", systemImage: "lock", route: .privacy, id: "ratings.privacy")
                Divider()
                InfoLinkRow(
                    title: "For landlords", detail: "Get a building inspected or reply to a report",
                    systemImage: "building.2", route: .landlords(buildingID: nil), id: "ratings.landlords"
                )
                Divider()
                InfoLinkRow(title: "About and contact", systemImage: "info.circle", route: .about, id: "ratings.about")
            }
            .card()
        }
    }
}
