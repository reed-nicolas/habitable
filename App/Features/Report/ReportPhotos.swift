import PhotosUI
import SwiftUI
import os

/// R3 "Photos (optional)": up to three photos, kept in the draft until the report is sent.
struct ReportPhotosSection: View {
    @Environment(ReportFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pickerItems: [PhotosPickerItem] = []

    var body: some View {
        let photos = flow.draft.photos
        Section {
            if !photos.isEmpty {
                PhotoRow {
                    ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                        PhotoThumbnail(id: photo.id) { PhotoEncoder.thumbnail(of: photo.jpeg, maxPixelSize: $0) }
                            .overlay(alignment: .topTrailing) {
                                removeButton(photo, label: "Remove photo \(index + 1) of \(photos.count)")
                            }
                            .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                    }
                }
            }
            if flow.isImportingPhotos {
                ProgressView()
                    .frame(maxWidth: .infinity)
            } else if photos.count < PhotoEncoder.maxPerReport {
                PhotosPicker(
                    selection: $pickerItems,
                    maxSelectionCount: PhotoEncoder.maxPerReport - photos.count,
                    selectionBehavior: .ordered,
                    matching: .images
                ) {
                    Label("Add photos", systemImage: "photo.badge.plus")
                        .foregroundStyle(.accent)
                }
                .accessibilityIdentifier("report.addPhotos")
            }
        } header: {
            SectionHeader("Photos (optional)")
        } footer: {
            Text("Photos are never published. Location data is removed.")
        }
        .onChange(of: pickerItems) { _, items in
            guard !items.isEmpty else { return }
            pickerItems = []
            flow.importPhotos(items)
        }
    }

    private func removeButton(_ photo: EncodedPhoto, label: String) -> some View {
        Button(label, systemImage: "xmark.circle.fill") {
            withAnimation(Design.Motion.quick) { flow.draft.photos.removeAll { $0.id == photo.id } }
        }
        .labelStyle(.iconOnly)
        .font(.hhTitle3)
        .symbolRenderingMode(.palette)
        .foregroundStyle(.onButton, .buttonFill)
        .frame(width: Design.Size.minHit, height: Design.Size.minHit)
        .contentShape(.rect)
        .offset(x: Design.Space.s, y: -Design.Space.s)
        .buttonStyle(.plain)
    }
}

extension ReportFlow {
    /// Re-encodes each picked photo off the main actor; a photo that can't be read is skipped.
    func importPhotos(_ items: [PhotosPickerItem]) {
        guard photoImport == nil else { return }
        photoImport = Task {
            defer { photoImport = nil }
            for item in items {
                guard !Task.isCancelled, draft.photos.count < PhotoEncoder.maxPerReport else { break }
                do {
                    guard let data = try await item.loadTransferable(type: Data.self) else { continue }
                    let photo = try await Task.detached { try PhotoEncoder.encode(data) }.value
                    guard !Task.isCancelled else { break }
                    draft.photos.append(photo)
                } catch {
                    Logger.app.error("Couldn't import a photo: \(error)")
                }
            }
        }
    }

    func cancelPhotoImport() {
        photoImport?.cancel()
        photoImport = nil
    }
}

/// S19 "Photos": thumbnails that open a full-screen viewer.
struct ReportPhotosDetailSection: View {
    let attachments: [Attachment]
    @Environment(AppModel.self) private var model
    @State private var viewing: Attachment?

    var body: some View {
        Section {
            PhotoRow {
                ForEach(Array(attachments.enumerated()), id: \.element.id) { index, attachment in
                    Button {
                        viewing = attachment
                    } label: {
                        PhotoThumbnail(id: attachment.id) { [url = model.photoURL(attachment)] in
                            PhotoEncoder.thumbnail(at: url, maxPixelSize: $0)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Photo \(index + 1) of \(attachments.count)")
                    .accessibilityIdentifier("reportDetail.photo.\(index)")
                }
            }
        } header: {
            SectionHeader("Photos")
        }
        .fullScreenCover(item: $viewing) { attachment in
            PhotoViewer(attachments: attachments, selection: attachment.id)
        }
    }
}

private struct PhotoViewer: View {
    let attachments: [Attachment]
    @State var selection: UUID
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TabView(selection: $selection) {
                ForEach(Array(attachments.enumerated()), id: \.element.id) { index, attachment in
                    FullPhoto(url: model.photoURL(attachment))
                        .accessibilityLabel("Photo \(index + 1) of \(attachments.count)")
                        .tag(attachment.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: attachments.count > 1 ? .always : .never))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .background(.plainBackground)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                        .accessibilityIdentifier("photoViewer.done")
                }
            }
        }
        .accessibilityIdentifier("photoViewer")
    }
}

private struct FullPhoto: View {
    let url: URL
    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFit()
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: url) {
            image = await Task.detached { [url] in PhotoEncoder.thumbnail(at: url, maxPixelSize: PhotoEncoder.maxPixelSize) }.value
        }
    }
}

/// Thumbnails in a row, stacked at accessibility text sizes (screen spec 0.4).
private struct PhotoRow<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Design.Space.s))
            : AnyLayout(HStackLayout(spacing: Design.Space.s))
        layout { content }
            .padding(.vertical, Design.Space.xxs)
    }
}

/// A square, rounded thumbnail decoded off the main actor at the screen's pixel size.
private struct PhotoThumbnail: View {
    let id: UUID
    let load: @Sendable (Int) -> CGImage?
    @Environment(\.displayScale) private var displayScale
    @State private var image: CGImage?

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.clear
            }
        }
        .frame(width: Design.Size.photoThumbnail, height: Design.Size.photoThumbnail)
        .background(.subtleFill)
        .clipShape(.rect(cornerRadius: Design.Radius.thumb))
        .task(id: id) {
            let pixels = Int(Design.Size.photoThumbnail * displayScale)
            image = await Task.detached { [load] in load(pixels) }.value
        }
    }
}
