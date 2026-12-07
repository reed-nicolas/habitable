import SwiftUI

/// S2 Home, the Home tab root.
struct HomeView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.Space.s) {
                HomeHeader()
                FavoritesSection()
                YourReportsSection()
                HomeSection(title: "If something's wrong at home") {
                    InfoLinkRow(
                        title: "Who to contact", detail: "Emergency, repairs, rent, and campus help",
                        systemImage: "phone", route: .resources, id: "home.resources"
                    )
                    .homeRowPadding()
                    CardDivider()
                    InfoLinkRow(
                        title: "Health risks at home", detail: "Mold, cold homes, smoke, heat, and more",
                        systemImage: "heart.text.square", route: .explainer(id: AppRoute.allExplainersID), id: "home.explainers"
                    )
                    .homeRowPadding()
                }
                HomeSection(title: "About") {
                    InfoLinkRow(
                        title: "How this works", detail: "Grades, rent, privacy, and sources",
                        systemImage: "questionmark.circle", route: .ratings(section: nil), id: "home.howItWorks"
                    )
                    .homeRowPadding()
                    CardDivider()
                    InfoLinkRow(
                        title: "About and contact", detail: "The proposal, credits, and contact",
                        systemImage: "info.circle", route: .about, id: "home.about"
                    )
                    .homeRowPadding()
                }
            }
            .padding(.horizontal, Design.Space.m)
            .padding(.bottom, Design.Space.l)
            .frame(maxWidth: Design.Size.readingWidth)
            .frame(maxWidth: .infinity)
        }
        .background(.groupedBackground)
        .navigationTitle("Home")
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// The Berkeley Blue header card with the app's title, its sentence and the two equal actions.
private struct HomeHeader: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            VStack(alignment: .leading, spacing: Design.Size.titleRuleGap) {
                Text("Habitable")
                    .font(.hhLargeTitle)
                    .foregroundStyle(.heroInk)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("home.title")
                TitleRule()
            }
            Text("Health grades for off-campus housing, and a place to report problems.")
                .font(.hhBody)
                .foregroundStyle(.heroInkSecondary)
                .padding(.bottom, Design.Space.xxs)
            Button("Find a healthy apartment", systemImage: "magnifyingglass") {
                model.showAllBuildings()
            }
            .buttonStyle(HeroButtonStyle())
            .accessibilityIdentifier("home.findApartment")
            Button("Report a problem", systemImage: "exclamationmark.bubble") {
                model.present(.reportFlow(prefillBuildingID: nil))
            }
            .buttonStyle(HeroButtonStyle())
            .accessibilityIdentifier("home.reportProblem")
        }
        .padding(Design.Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.hero, in: .rect(cornerRadius: Design.Radius.hero))
        .padding(.top, Design.Space.xs)
    }
}

/// Full-width gold capsule; both Home actions use it so they carry equal weight.
private struct HeroButtonStyle: ButtonStyle {
    @Environment(\.dynamicTypeSize) private var typeSize

    func makeBody(configuration: Configuration) -> some View {
        // Like PrimaryButton, the icon drops at accessibility sizes so long words get the full width.
        Group {
            if typeSize.isAccessibilitySize {
                configuration.label.labelStyle(.titleOnly)
            } else {
                configuration.label
            }
        }
        .font(.hhHeadline)
        .foregroundStyle(.onGold)
        .multilineTextAlignment(.center)
        .padding(.vertical, Design.Space.xs)
        .frame(maxWidth: .infinity, minHeight: Design.Size.heroButtonHeight)
        .padding(.horizontal, Design.Space.m)
        .background(.gold, in: shape)
        .opacity(configuration.isPressed ? 0.8 : 1)
        .contentShape(shape)
    }

    /// A capsule on one line; wrapped labels at large text sizes keep rounded corners that don't clip them.
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Design.Size.heroButtonHeight / 2)
    }
}

private struct FavoritesSection: View {
    @Environment(AppModel.self) private var model
    private let limit = 5

    var body: some View {
        let favorites = model.favoriteIDs.compactMap(model.assessment(for:))
        HomeSection(title: "Favorites", headingID: "home.favorites") {
            if favorites.isEmpty {
                Text("Tap ♡ on a building to save it here.")
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                    .padding(Design.Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel("Tap the heart on a building to save it here.")
                    .accessibilityIdentifier("home.favorites.empty")
            } else {
                ForEach(Array(favorites.prefix(limit).enumerated()), id: \.element.id) { index, assessment in
                    if index > 0 { CardDivider() }
                    NavigationLink(value: AppRoute.building(id: assessment.id)) {
                        CardRow { BuildingRow(assessment: assessment, badgeSize: Design.Size.badgeRowCompact) }
                    }
                    .accessibilityIdentifier("home.favorites.row.\(assessment.id)")
                }
                if favorites.count > limit {
                    CardDivider()
                    SeeAllButton(id: "home.favorites.seeAll") { model.showAllBuildings() }
                }
            }
        }
    }
}

private struct YourReportsSection: View {
    @Environment(AppModel.self) private var model
    private let limit = 2

    var body: some View {
        let items = MyItem.newestFirst(reports: model.reports, letters: model.letters)
        HomeSection(title: "Your reports", headingID: "home.yourReports") {
            if items.isEmpty {
                Text("Your reports and letters appear here.")
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                    .padding(Design.Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("home.yourReports.empty")
            } else {
                ForEach(Array(items.prefix(limit).enumerated()), id: \.element.id) { index, item in
                    if index > 0 { CardDivider() }
                    Button { model.openMyItem(item.id) } label: {
                        CardRow {
                            Group {
                                switch item {
                                case .report(let report): ReportRow(report: report)
                                case .letter(let letter): LetterRow(letter: letter)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .accessibilityIdentifier("home.yourReports.row.\(item.uuid)")
                }
                if items.count > limit {
                    CardDivider()
                    SeeAllButton(id: "home.yourReports.seeAll") { model.showAllMyItems() }
                }
            }
        }
    }
}

/// A report or letter as Home lists them together.
enum MyItem: Identifiable {
    case report(Report)
    case letter(Letter)

    var id: MyItemID {
        switch self {
        case .report(let report): .report(report.id)
        case .letter(let letter): .letter(letter.id)
        }
    }

    var uuid: UUID {
        switch self {
        case .report(let report): report.id
        case .letter(let letter): letter.id
        }
    }

    private var date: Date {
        switch self {
        case .report(let report): report.reportedAt
        case .letter(let letter): letter.createdAt
        }
    }

    static func newestFirst(reports: [Report], letters: [Letter]) -> [MyItem] {
        (reports.map(MyItem.report) + letters.map(MyItem.letter)).sorted { $0.date > $1.date }
    }
}

private struct SeeAllButton: View {
    let id: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CardRow {
                Text("See all")
                    .font(.hhBody)
                    .foregroundStyle(.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .accessibilityIdentifier(id)
    }
}

/// A heading over one flat surface card.
private struct HomeSection<Content: View>: View {
    let title: String
    var headingID: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            SectionHeader(title)
                .padding(.horizontal, Design.Space.xxs)
                .accessibilityIdentifier(headingID ?? "")
            VStack(spacing: 0) { content }
                .background(.surface, in: .rect(cornerRadius: Design.Radius.card))
                .buttonStyle(.plain)
        }
        .padding(.top, Design.Space.m)
    }
}

/// A tappable card row with a trailing chevron and a 52 pt minimum height.
private struct CardRow<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: Design.Space.s) {
            content
            Chevron()
        }
        .frame(minHeight: Design.Size.minHit)
        .homeRowPadding()
        .contentShape(.rect)
    }
}

private extension View {
    func homeRowPadding() -> some View {
        padding(.horizontal, Design.Space.m).padding(.vertical, Design.Space.s)
    }
}

private struct CardDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, Design.Space.m)
    }
}
