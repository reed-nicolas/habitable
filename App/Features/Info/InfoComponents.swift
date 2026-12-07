import SwiftUI

/// The in-content title with the gold rule, as drawn for About, How this works and For landlords.
/// The navigation bar keeps the title for back buttons and VoiceOver but doesn't draw it.
struct ScreenHeader<Lead: View>: View {
    let title: String
    @ViewBuilder let lead: Lead

    init(title: String, @ViewBuilder lead: () -> Lead) {
        self.title = title
        self.lead = lead()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            Text(title)
                .font(.hhTitle)
                .foregroundStyle(.ink)
                .accessibilityAddTraits(.isHeader)
            TitleRule()
                .padding(.bottom, Design.Space.xxs)
            lead
                .font(.hhSubheadline)
                .foregroundStyle(.inkSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension ScreenHeader where Lead == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

extension View {
    /// Inline navigation title that the bar doesn't draw, because `ScreenHeader` shows it in the content.
    func contentTitle(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
    }

    /// Caps text at the reading width on wide screens and keeps the grouped background behind it.
    func readableColumn() -> some View {
        frame(maxWidth: Design.Size.readingWidth)
            .frame(maxWidth: .infinity)
            .background(.groupedBackground)
    }
}

/// A heading with its paragraphs, as S8 lays out each rule.
struct InfoBlock<Content: View>: View {
    let title: String?
    let headingID: String?
    @ViewBuilder let content: Content

    /// `headingID` goes on the heading; an identifier on the whole block would replace its children's.
    init(_ title: String? = nil, headingID: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.headingID = headingID
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            if let title {
                SectionHeader(title)
                    .accessibilityIdentifier(headingID ?? "")
            }
            content
                .font(.hhSubheadline)
                .foregroundStyle(.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A navigation row with an accent symbol and a chevron, for cards outside a `List`.
struct InfoLinkRow: View {
    let title: String
    var detail: String?
    let systemImage: String
    let route: AppRoute
    let id: String

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: Design.Space.s) {
                Label {
                    VStack(alignment: .leading, spacing: Design.Space.xxs) {
                        Text(title)
                            .font(.hhBody)
                            .foregroundStyle(.ink)
                        if let detail {
                            Text(detail)
                                .font(.hhFootnote)
                                .foregroundStyle(.inkSecondary)
                        }
                    }
                } icon: {
                    RowIcon(systemImage: systemImage)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .frame(minHeight: Design.Size.minHit)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }
}
