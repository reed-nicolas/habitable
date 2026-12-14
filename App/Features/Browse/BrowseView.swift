import SwiftUI

/// S3 Browse, the Browse tab root. A split view on both devices: the iPhone collapses it into a stack.
struct BrowseView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var compactColumn = NavigationSplitViewColumn.sidebar

    var body: some View {
        @Bindable var model = model
        NavigationSplitView(preferredCompactColumn: $compactColumn) {
            Group {
                switch model.browseMode {
                case .list: BrowseList()
                // The collapsed iPhone stack pushes only on a List selection, so a pin also asks for the detail column.
                case .map: BrowseMap { compactColumn = .detail }
                }
            }
                .navigationTitle("Browse")
                // The always-visible search drawer collapses a large title on iPhone, so the compact column uses an inline one.
                .navigationBarTitleDisplayMode(sizeClass == .compact ? .inline : .large)
                .searchable(text: $model.browseSearch, placement: .navigationBarDrawer(displayMode: .always), prompt: "Street or building name")
                .toolbar { BrowseToolbar() }
                // Below the search field rather than in the principal slot, where it would hide the inline title.
                .safeAreaBar(edge: .top) { BrowseModePicker() }
                .safeAreaBar(edge: .bottom) {
                    if !model.compareSelection.isEmpty {
                        CompareAccessory()
                    }
                }
                .navigationSplitViewColumnWidth(Design.Size.listColumn)
        } detail: {
            NavigationStack(path: $model.browsePath) {
                Group {
                    if let id = model.browseSelection {
                        BuildingView(buildingID: id)
                    } else {
                        ContentUnavailableView(
                            "Choose a building",
                            systemImage: "building.2",
                            description: Text("Its grade, value for rent, and history appear here.")
                        )
                    }
                }
                .appRouteDestinations()
            }
        }
        // On iPhone a pin's building stays selected after Back, and the List would open it again as it appears.
        .onChange(of: model.browseMode) {
            if sizeClass == .compact { model.browseSelection = nil }
        }
    }
}

private struct BrowseList: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        @Bindable var model = model
        let results = model.browseResults(search: model.browseSearch)
        let favorites = results.filter { model.isFavorite($0.id) }
        let others = results.filter { !favorites.map(\.id).contains($0.id) }

        List(selection: $model.browseSelection) {
            if sizeClass == .regular {
                BrowseHeader()
            }
            if favorites.isEmpty {
                rows(others, idPrefix: "browse.row")
            } else {
                Section {
                    rows(favorites, idPrefix: "browse.favorites.row")
                } header: {
                    SectionHeader("Favorites").accessibilityIdentifier("browse.favorites")
                }
                if !others.isEmpty {
                    Section {
                        rows(others, idPrefix: "browse.row")
                    } header: {
                        SectionHeader("Other buildings").accessibilityIdentifier("browse.others")
                    }
                }
            }
        }
        .listStyle(.plain)
        .accessibilityIdentifier("browse.list")
        .overlay {
            if results.isEmpty {
                BrowseEmptyState()
            }
        }
    }

    private func rows(_ items: [BuildingAssessment], idPrefix: String) -> some View {
        ForEach(items) { assessment in
            BrowseRow(assessment: assessment, identifier: "\(idPrefix).\(assessment.id)")
                .tag(assessment.id)
        }
    }
}

/// Shown when search or filters leave no building, over the list or the map.
struct BrowseEmptyState: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.searchMatches(model.browseSearch).isEmpty {
            ContentUnavailableView.search(text: model.browseSearch)
        } else {
            ContentUnavailableView {
                Label("No buildings match these filters", systemImage: "line.3.horizontal.decrease.circle")
            } description: {
                Text("Try another neighborhood or clear filters.")
            } actions: {
                Button("Clear filters") { model.neighborhoodFilter = [] }
            }
        }
    }
}

/// The gold title rule, which sits only under a large title.
private struct BrowseHeader: View {
    var body: some View {
        TitleRule()
            .listRowSeparator(.hidden)
            .selectionDisabled()
    }
}

private struct BrowseRow: View {
    let assessment: BuildingAssessment
    let identifier: String
    @Environment(AppModel.self) private var model

    var body: some View {
        let isComparing = model.isComparing(assessment.id)
        let isFavorite = model.isFavorite(assessment.id)
        HStack(spacing: Design.Space.s) {
            BuildingRow(assessment: assessment)
                .accessibilityIdentifier(identifier)
            Button(isComparing ? "Remove from compare" : "Add to compare",
                   systemImage: isComparing ? "checkmark.circle.fill" : "plus.circle") {
                model.toggleCompare(assessment.id)
            }
            .labelStyle(.iconOnly)
            .font(.title2)
            .foregroundStyle(isComparing ? AnyShapeStyle(.accent) : AnyShapeStyle(.inkSecondary))
            .frame(width: Design.Size.minHit, height: Design.Size.minHit)
            .contentShape(.rect)
            .buttonStyle(.borderless)
            .disabled(model.compareIsFull(excluding: assessment.id))
            .accessibilityIdentifier("browse.compareToggle.\(assessment.id)")
        }
        .listRowBackground(model.browseSelection == assessment.id ? Color.accentTint : nil)
        .swipeActions {
            Button(isFavorite ? "Remove from favorites" : "Favorite", systemImage: isFavorite ? "heart.slash" : "heart") {
                model.toggleFavorite(assessment.id)
            }
            .tint(.accent)
        }
    }
}

enum BrowseMode: Hashable {
    case list, map
}

private struct BrowseModePicker: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Picker("View", selection: $model.browseMode) {
            Text("List").tag(BrowseMode.list)
            Text("Map").tag(BrowseMode.map)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, Design.Space.m)
        .padding(.bottom, Design.Space.xs)
        .accessibilityIdentifier("browse.modePicker")
    }
}

private struct BrowseToolbar: ToolbarContent {
    @Environment(AppModel.self) private var model

    var body: some ToolbarContent {
        @Bindable var model = model
        ToolbarItemGroup(placement: .primaryAction) {
            Menu {
                Picker("Sort by", selection: $model.sort) {
                    ForEach(BuildingSort.allCases) { Text($0.title).tag($0) }
                }
            } label: {
                ToolbarTextLabel(title: "Sort", systemImage: "arrow.up.arrow.down")
            }
            .accessibilityIdentifier("browse.sort")

            Button {
                model.present(.filters)
            } label: {
                HStack(spacing: Design.Space.xxs) {
                    ToolbarTextLabel(title: "Filter", systemImage: "line.3.horizontal.decrease")
                    if !model.neighborhoodFilter.isEmpty {
                        Text("\(model.neighborhoodFilter.count)")
                            .font(.hhCaption.weight(.bold))
                            .foregroundStyle(.onGold)
                            .padding(.horizontal, Design.Space.xs)
                            .padding(.vertical, Design.Space.xxs / 2)
                            .background(.gold, in: .capsule)
                    }
                }
            }
            .accessibilityLabel(model.neighborhoodFilter.isEmpty ? "Filter" : "Filter, \(model.neighborhoodFilter.count) active")
            .accessibilityIdentifier("browse.filters")
        }
    }
}

/// Toolbar items collapse a `Label` to its icon; Sort and Filter always show their words.
private struct ToolbarTextLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: Design.Space.xxs) {
            Image(systemName: systemImage)
            Text(title)
        }
        .fixedSize()
    }
}

/// Names the selected buildings in selection order, beside one prominent button.
private struct CompareAccessory: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let names = model.compareSelection.compactMap { model.catalog.building($0)?.name }
        let button = Button {
            model.present(.compare)
        } label: {
            Text(names.count < 2 ? "Select 1 more to compare" : "Compare (\(names.count))")
                .multilineTextAlignment(.center)
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil)
        }
        .font(.hhHeadline)
        .buttonStyle(.glassProminent)
        .tint(.buttonFill)
        .foregroundStyle(.onButton)
        .disabled(names.count < 2)

        Group {
            // The names are hidden at accessibility sizes, so the button takes the full width to keep "Compare (2)" on one line.
            if typeSize.isAccessibilitySize {
                button
            } else {
                HStack(spacing: Design.Space.s) {
                    Text(serialList(names))
                        .font(.hhSubheadline.weight(.semibold))
                        .foregroundStyle(.ink)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    button
                }
                .padding(.leading, Design.Space.m)
                .padding(.trailing, Design.Space.xs)
                .padding(.vertical, Design.Space.xs)
                .glassEffect(.regular, in: .capsule)
            }
        }
        .padding(.horizontal, Design.Space.m)
        .padding(.bottom, Design.Space.xs)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("browse.compareAccessory")
    }
}
