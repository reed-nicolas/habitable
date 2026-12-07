import SwiftUI

/// S14 Who to contact, grouped in the catalog's `resourceGroups` order.
struct ResourcesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let catalog = model.catalog
        List {
            Section {
                Text("If anyone is in danger, call 911 first. These offices help with repairs, rent, and health. They don't receive anything from this app.")
                    .font(.hhSubheadline)
            }
            ForEach(catalog.resourceGroups) { group in
                Section {
                    ForEach(catalog.resources.filter { $0.groupId == group.id }) { resource in
                        ResourceRow(resource: resource)
                    }
                } header: {
                    SectionHeader(group.title)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .readableColumn()
        .accessibilityIdentifier("resources.list")
        .navigationTitle("Who to contact")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ResourceRow: View {
    let resource: Resource

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.xs) {
            VStack(alignment: .leading, spacing: Design.Space.xxs) {
                Text(resource.name)
                    .font(.hhHeadline)
                Text(resource.summary)
                    .font(.hhSubheadline)
                    .foregroundStyle(.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("resources.row.\(resource.id)")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(resource.phones, id: \.number) { phone in
                    PhoneLink(phone: phone)
                        .accessibilityIdentifier(phone.number == "911" ? "resources.call911" : "resources.call.\(phone.number)")
                }
                if let email = resource.email, let url = URL(string: "mailto:\(email.address)") {
                    Link(destination: url) {
                        ActionLabel(email.label, systemImage: "envelope")
                    }
                }
                if let website = resource.website {
                    Link(destination: website.url) {
                        ActionLabel(website.label, systemImage: "arrow.up.right.square")
                    }
                }
            }
        }
        .font(.hhSubheadline)
        .buttonStyle(.borderless)
        .padding(.vertical, Design.Space.xxs)
    }
}
