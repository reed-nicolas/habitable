import SwiftUI

/// S23 Commission reinspection requested: the reason and what happens next. Neutral, never alarming.
struct ReinspectionView: View {
    let buildingID: String
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if let assessment = model.assessment(for: buildingID),
               let requestedOn = assessment.reinspectionRequestedOn,
               let anchor = assessment.anchor {
                List {
                    Section {
                        VStack(alignment: .leading, spacing: Design.Space.xs) {
                            Label {
                                Text("Requested \(DisplayFormat.day(requestedOn))")
                                    .font(.hhHeadline)
                                    .foregroundStyle(.ink)
                            } icon: {
                                Image(systemName: "arrow.clockwise").foregroundStyle(.accent)
                            }
                            if let reason = assessment.building.reinspectionReason {
                                Text("Requested by the Housing Commission \(reason).")
                                    .accessibilityIdentifier("reinspection.reason")
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Section {
                        Text("The Housing Commission sends its inspector. A new full inspection that meets the grading rules replaces the grade, whatever it finds.")
                            .accessibilityIdentifier("reinspection.next")
                    } header: {
                        SectionHeader("What happens next")
                    }
                    Section {
                        Text(untilThen(assessment, anchor: anchor))
                    } header: {
                        SectionHeader("Until then")
                    }
                    Section {
                        NavigationLink("How this works", value: AppRoute.ratings(section: nil))
                    }
                }
                .listStyle(.insetGrouped)
                .frame(maxWidth: Design.Size.readingWidth)
                .frame(maxWidth: .infinity)
                .scrollContentBackground(.hidden)
                .background(.groupedBackground)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("reinspection.list")
            }
        }
        .navigationTitle("Commission reinspection requested")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// "The current grade stays: Grade B, from the Housing Commission inspection of Oct 2026. …"
    private func untilThen(_ assessment: BuildingAssessment, anchor: Inspection) -> String {
        let month = DisplayFormat.month(anchor.inspectedOn.yearMonth)
        return "The current grade stays: \(assessment.stateText), from the \(anchor.kindInSentence) of \(month). Reports and City findings show beside it and never change it."
    }
}
