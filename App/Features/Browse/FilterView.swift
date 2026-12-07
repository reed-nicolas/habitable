import SwiftUI

/// S3 Filter sheet. Only the Neighborhood section ships; the Cut-first sections stay hidden.
struct FilterView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var selection: Set<String> = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(model.catalog.neighborhoods) { neighborhood in
                        Toggle(neighborhood.name, isOn: binding(for: neighborhood.id))
                            .accessibilityIdentifier("filters.neighborhood.\(neighborhood.id)")
                    }
                } header: {
                    SectionHeader("Neighborhood")
                }
                Section {
                    Button("Clear filters") { selection = [] }
                        .disabled(selection.isEmpty)
                        .accessibilityIdentifier("filters.clear")
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Show results") {
                        model.neighborhoodFilter = selection
                        dismiss()
                    }
                    .accessibilityIdentifier("filters.apply")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filters.sheet")
        .onAppear { selection = model.neighborhoodFilter }
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding {
            selection.contains(id)
        } set: { isOn in
            if isOn { selection.insert(id) } else { selection.remove(id) }
        }
    }
}
