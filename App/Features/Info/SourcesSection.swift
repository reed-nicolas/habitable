import SwiftUI

/// S12 Sources, the last section of S8 and the app's only list of sources.
struct SourcesSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        InfoBlock("Sources", headingID: "ratings.sources") {
            Text("MLA 9.")
                .foregroundStyle(.inkSecondary)
            VStack(alignment: .leading, spacing: Design.Space.s) {
                ForEach(model.catalog.sources.sorted { $0.number < $1.number }) { source in
                    if source.number > 1 { Divider() }
                    SourceRow(source: source)
                }
            }
            .card()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("sources.list")
            Text("Font: Nunito, SIL Open Font License.")
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
        }
    }
}

private struct SourceRow: View {
    let source: Source
    @ScaledMetric(relativeTo: .footnote) private var numberWidth = 22

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Design.Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Design.Space.s) {
                Text("\(source.number).")
                    .monospacedDigit()
                    .foregroundStyle(.inkSecondary)
                    .frame(minWidth: numberWidth, alignment: .trailing)
                Text(citation)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("sources.row.\(source.number)")
            OpenSourceButton(source: source)
        }
        .font(.hhFootnote)
    }

    /// Citations carry Markdown italics only.
    private var citation: AttributedString {
        (try? AttributedString(markdown: source.citation)) ?? AttributedString(source.citation)
    }
}

private struct OpenSourceButton: View {
    let source: Source

    var body: some View {
        Group {
            if source.links.count > 1 {
                Menu {
                    ForEach(source.links, id: \.url) { link in
                        Link(link.label, destination: link.url)
                    }
                } label: {
                    icon
                }
            } else if let link = source.links.first {
                Link(destination: link.url) { icon }
            }
        }
        .accessibilityLabel("Open source \(source.number)")
        .accessibilityIdentifier("sources.open.\(source.number)")
    }

    private var icon: some View {
        Image(systemName: "arrow.up.right.square")
            .font(.hhBody)
            .frame(minWidth: Design.Size.minHit, minHeight: Design.Size.minHit)
            .contentShape(.rect)
    }
}
