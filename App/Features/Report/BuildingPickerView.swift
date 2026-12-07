import SwiftUI

/// R3's building picker: favorites, every building, and a way to type an address.
struct BuildingPickerView: View {
    @Environment(AppModel.self) private var model
    @Environment(ReportFlow.self) private var flow
    @State private var query = ""

    var body: some View {
        let matches = model.assessments
            .filter { query.isEmpty || $0.building.name.localizedStandardContains(query) || $0.building.street.localizedStandardContains(query) }
            .sorted { $0.building.name.localizedStandardCompare($1.building.name) == .orderedAscending }
        let favorites = matches.filter { model.isFavorite($0.id) }
        List {
            if !favorites.isEmpty {
                Section {
                    rows(favorites)
                } header: {
                    SectionHeader("Favorites")
                }
            }
            Section {
                rows(matches)
                NavigationLink(value: ReportFlow.Step.manualAddress) {
                    Label("My building isn't listed", systemImage: "plus")
                }
                .accessibilityIdentifier("report.manualAddress")
            } header: {
                SectionHeader("All buildings")
            }
        }
        .searchable(text: $query, prompt: "Street or building name")
        .navigationTitle("Choose your building")
        .navigationBarTitleDisplayMode(.inline)
        .reportFlowCancel()
        .accessibilityIdentifier("report.buildingSearch")
    }

    private func rows(_ assessments: [BuildingAssessment]) -> some View {
        ForEach(assessments) { assessment in
            Button {
                flow.draft.building = .catalog(buildingId: assessment.id)
                flow.path.removeLast()
            } label: {
                BuildingRow(assessment: assessment)
            }
            .accessibilityIdentifier("report.building.row.\(assessment.id)")
        }
    }
}

/// "My building isn't listed": a street address typed by the student.
struct ManualAddressView: View {
    @Environment(ReportFlow.self) private var flow

    var body: some View {
        @Bindable var draft = flow.draft
        Form {
            Section {
                TextField("Street address", text: $draft.typedStreet, prompt: Text("2400 Example St"))
                    .textContentType(.streetAddressLine1)
                    .submitLabel(.done)
                    .onSubmit(save)
                    .accessibilityIdentifier("report.manual.street")
            } footer: {
                Text("Berkeley, CA.")
            }
        }
        .navigationTitle("Street address")
        .navigationBarTitleDisplayMode(.inline)
        .reportFlowCancel()
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", systemImage: "checkmark", action: save)
                    .disabled(trimmedStreet.isEmpty)
            }
        }
        .onAppear {
            if flow.draft.typedStreet.isEmpty, case .manual(let street) = flow.draft.building { flow.draft.typedStreet = street }
        }
    }

    private var trimmedStreet: String {
        flow.draft.typedStreet.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func save() {
        guard !trimmedStreet.isEmpty else { return }
        flow.draft.building = .manual(street: trimmedStreet)
        flow.path.removeLast(2)
    }
}
