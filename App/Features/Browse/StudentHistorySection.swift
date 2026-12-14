import SwiftUI

/// S6 Student issue history and owner reply, inline in S4. Disputed entries never appear.
struct StudentHistorySection: View {
    let assessment: BuildingAssessment

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xxs) {
            CardSectionHeader("Student issue history")
            Group {
                Text("Reports from tenants. They don't affect the grade.")
                    .font(.hhFootnote)
                    .foregroundStyle(.inkSecondary)
                NavigationLink("What happens to your report", value: AppRoute.privacy)
                    .font(.hhFootnote.weight(.semibold))
                    .foregroundStyle(.accent)
                    .frame(minHeight: Design.Size.minHit)
            }
            .padding(.horizontal, Design.Space.xxs)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("building.studentHistory")

        VStack(alignment: .leading, spacing: 0) {
            if let summary = assessment.summaryLine {
                Text(summary)
                    .font(.hhHeadline)
                    .foregroundStyle(.ink)
                    .padding(.bottom, Design.Space.xs)
                    .accessibilityIdentifier("building.summaryLine")
            }
            if assessment.isSmallBuilding {
                smallBuildingRows
            } else {
                let entries = assessment.visibleHistory
                if entries.isEmpty {
                    Text("No reports yet.")
                        .font(.hhSubheadline)
                        .foregroundStyle(.inkSecondary)
                }
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    if index > 0 || assessment.summaryLine != nil { Divider().overlay(.hairline) }
                    HistoryRow(entry: entry, snapshotYear: assessment.snapshotDate.year)
                }
            }
        }
        .card()
    }

    @ViewBuilder private var smallBuildingRows: some View {
        Text("This building has fewer than 8 units, so reports show grouped by season and type. A lone report is held until a second one arrives.")
            .font(.hhFootnote)
            .foregroundStyle(.inkSecondary)
            .padding(.bottom, Design.Space.xs)
            .accessibilityIdentifier("building.smallBuildingNote")
        let groups = assessment.historyGroups
        if groups.isEmpty {
            Divider().overlay(.hairline)
            Text("No reports to show yet.")
                .font(.hhSubheadline)
                .foregroundStyle(.inkSecondary)
                .padding(.vertical, Design.Space.s)
        }
        ForEach(groups) { group in
            Divider().overlay(.hairline)
            HStack(alignment: .top, spacing: Design.Space.s) {
                Image(systemName: group.key.category.symbolName)
                    .foregroundStyle(.inkSecondary)
                    .frame(width: Design.Space.l)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Design.Space.xs) {
                    Text(group.title)
                        .font(.hhHeadline)
                        .foregroundStyle(.ink)
                    Text(group.countLine)
                        .font(.hhFootnote)
                        .foregroundStyle(.inkSecondary)
                }
            }
            .padding(.vertical, Design.Space.s)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    let snapshotYear: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            HStack(alignment: .top, spacing: Design.Space.s) {
                Image(systemName: entry.category.symbolName)
                    .foregroundStyle(.inkSecondary)
                    .frame(width: Design.Space.l)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Design.Space.xs) {
                    Text(entry.title)
                        .font(.hhHeadline)
                        .foregroundStyle(.ink)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: Design.Space.xs) { statusLabels.fixedSize() }
                        VStack(alignment: .leading, spacing: Design.Space.xxs) { statusLabels }
                    }
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("history.row.\(entry.id)")
            if let reply = entry.ownerReply {
                Label {
                    Text("Owner response, \(DisplayFormat.day(reply.date, omittingYear: snapshotYear)): \(reply.text)")
                } icon: {
                    Image(systemName: "arrowshape.turn.up.left")
                }
                .labelStyle(.tight)
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
                .padding(Design.Space.s)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.subtleFill, in: .rect(cornerRadius: Design.Radius.thumb))
                .padding(.leading, Design.Space.l + Design.Space.s)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("history.ownerReply.\(entry.id)")
            }
        }
        .padding(.vertical, Design.Space.s)
    }

    @ViewBuilder private var statusLabels: some View {
        StatusChip(entry)
            .accessibilityIdentifier("history.status.\(entry.id)")
        Label(entry.verificationText, systemImage: entry.verification == .cityVerified ? "checkmark.seal" : "person")
            .labelStyle(.tight)
            .font(.hhFootnote)
            .foregroundStyle(.inkSecondary)
            .accessibilityIdentifier("history.verification.\(entry.id)")
    }
}
