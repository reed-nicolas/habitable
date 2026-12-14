import SwiftUI

/// R4 What happens next: the sent line, the four steps, then the City request. Done is the only way out.
struct WhatHappensNextView: View {
    let reportID: UUID
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow
    @State private var appeared = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.Space.l) {
                Text(ReportSteps.sentLine)
                    .font(.hhBody)
                    .foregroundStyle(.ink)
                    .accessibilityIdentifier("report.sent")
                VStack(alignment: .leading, spacing: Design.Space.m) {
                    ForEach(Array(ReportSteps.all.enumerated()), id: \.offset) { index, step in
                        NumberedStep(number: index + 1, text: step)
                    }
                }
                .card()
                ifNotFixed
            }
            .padding(Design.Space.m)
            .frame(maxWidth: Design.Size.readingWidth)
            .frame(maxWidth: .infinity)
        }
        .background(.groupedBackground)
        .accessibilityIdentifier("report.next")
        .safeAreaBar(edge: .bottom) {
            PrimaryButton("Done") { model.activeSheet = nil }
                .accessibilityIdentifier("report.done")
                .padding(.horizontal, Design.Space.m)
                .padding(.bottom, Design.Space.xs)
                .frame(maxWidth: Design.Size.readingWidth)
        }
        .navigationTitle("What happens next")
        .navigationBarTitleDisplayMode(typeSize.isAccessibilitySize ? .inline : .large)
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear { appeared = true }
    }

    private var ifNotFixed: some View {
        VStack(alignment: .leading, spacing: Design.Space.s) {
            SectionHeader("If it isn't fixed")
            SecondaryButton("Prepare a City inspection request", systemImage: "checklist") {
                if let report = model.report(reportID) {
                    flow.path.append(AppRoute.cityRequest(details: report.details))
                }
            }
            .accessibilityIdentifier("report.cityRequest")
            if let report = model.report(reportID), !model.letters.contains(where: { $0.reportId == reportID }) {
                Button {
                    Task { await flow.writeLetter(for: report, model: model) }
                } label: {
                    Label("Write a letter to your landlord", systemImage: "doc.text")
                        .font(.hhHeadline)
                        .frame(maxWidth: .infinity, minHeight: Design.Size.minHit)
                }
                .accessibilityIdentifier("report.letterAfter")
            }
        }
    }
}
