import SwiftUI

/// Style guide 10: a neutral capsule whose leading symbol alone carries colour.
struct StatusChip: View {
    let text: String
    let symbol: String
    let symbolColor: Color

    init(_ finding: Finding) {
        text = finding.shortStatus
        symbol = finding.statusSymbol
        symbolColor = switch finding.status {
        case .open: finding.severity == .readiness ? .inkSecondary : .statusCaution
        case .correctedVerified: .statusGood
        case .ownerReportsFixed: .inkSecondary
        }
    }

    init(_ entry: HistoryEntry) {
        text = entry.statusText
        symbol = entry.status == .open ? "exclamationmark.circle.fill" : "checkmark.circle.fill"
        symbolColor = entry.status == .open ? .statusCaution : .statusGood
    }

    var body: some View {
        Label {
            Text(text).foregroundStyle(.ink)
        } icon: {
            Image(systemName: symbol).foregroundStyle(symbolColor)
        }
        .labelStyle(.tight)
        .font(.hhCaption.weight(.semibold))
        .padding(.horizontal, Design.Space.xs)
        .padding(.vertical, Design.Space.xxs)
        .background(.neutralFill, in: .capsule)
    }
}

/// One finding in a list: symbol, title, location and status. Opens the finding.
struct FindingRow: View {
    let buildingID: String
    let finding: Finding

    var body: some View {
        NavigationLink(value: AppRoute.finding(buildingID: buildingID, findingID: finding.id)) {
            HStack(alignment: .top, spacing: Design.Space.s) {
                FindingSymbol(finding: finding)
                VStack(alignment: .leading, spacing: Design.Space.xxs) {
                    Text(finding.title)
                        .font(.hhSubheadline.weight(.semibold))
                        .foregroundStyle(.ink)
                    Text(finding.location)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Design.Space.xs) { tags }
                        VStack(alignment: .leading, spacing: Design.Space.xxs) { tags }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .padding(.vertical, Design.Space.xs)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("building.finding.\(finding.id)")
    }

    /// Side by side when they fit, else stacked, so neither wraps a letter per line.
    @ViewBuilder private var tags: some View {
        StatusChip(finding)
        if finding.severity == .critical {
            Text("Critical")
                .font(.hhCaption.weight(.semibold))
                .foregroundStyle(.statusCritical)
                .fixedSize()
        }
    }
}

/// The category symbol, or the octagon for a critical finding.
struct FindingSymbol: View {
    let finding: Finding

    var body: some View {
        Group {
            if finding.severity == .critical {
                CriticalGlyph()
            } else {
                Image(systemName: finding.category.symbol)
                    .foregroundStyle(.inkSecondary)
            }
        }
        .font(.hhBody)
        .frame(width: Design.Space.l)
        .accessibilityHidden(true)
    }
}

/// A heading above a card, 28 pt below the previous block.
struct CardSectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(title)
                trailing
            }
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                SectionHeader(title)
                trailing
            }
        }
        .padding(.top, Design.Space.xl - Design.Space.s)
        .padding(.horizontal, Design.Space.xxs)
    }
}

extension CardSectionHeader where Trailing == EmptyView {
    init(_ title: String) {
        self.init(title: title) { EmptyView() }
    }
}
