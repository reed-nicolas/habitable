import MapKit
import SwiftUI

/// S3's map mode: one pin per building in the current results, on its street rather than its exact address.
struct BrowseMap: View {
    let onOpen: () -> Void
    @Environment(AppModel.self) private var model
    @State private var position = MapCameraPosition.region(MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.8657, longitude: -122.2611),
        span: MKCoordinateSpan(latitudeDelta: 0.028, longitudeDelta: 0.021)
    ))

    var body: some View {
        let results = model.browseResults(search: model.browseSearch)
        Map(position: $position) {
            ForEach(results) { assessment in
                let location = assessment.building.location
                Annotation(coordinate: CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)) {
                    Button {
                        model.openBuilding(assessment.id)
                        onOpen()
                    } label: {
                        // Dashed badges have no fill of their own, so they get a surface to stand out from the map.
                        GradeBadge(assessment, size: Design.Size.badgeInline)
                            .background(.surface, in: .rect(cornerRadius: Design.Size.badgeInline * Design.Size.badgeCornerRatio, style: .continuous))
                            .frame(width: Design.Size.minHit, height: Design.Size.minHit)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(assessment.building.name), \(assessment.badgeAccessibilityLabel)")
                    .accessibilityIdentifier("browse.map.pin.\(assessment.id)")
                } label: {
                    // A title would repeat each pin's name for VoiceOver and crowd neighboring pins; the badge is the marker label (S3).
                    EmptyView()
                }
            }
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .safeAreaInset(edge: .top, spacing: 0) {
            Text("Pins show the street, not the exact building.")
                .font(.hhFootnote)
                .foregroundStyle(.inkSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Design.Space.m)
                .padding(.vertical, Design.Space.xs)
                .background(.plainBackground)
        }
        .accessibilityIdentifier("browse.map")
        .overlay {
            if results.isEmpty {
                BrowseEmptyState()
            }
        }
    }
}
