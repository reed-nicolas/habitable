import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import PH101SustainableHousing

struct PhotoEncoderTests {
    /// A JPEG with GPS, EXIF and TIFF metadata, like a photo straight from a phone.
    private func cameraPhoto(width: Int, height: Int) throws -> Data {
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())
        let output = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil))
        let metadata: [CFString: Any] = [
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 37.8662, kCGImagePropertyGPSLatitudeRef: "N",
                                            kCGImagePropertyGPSLongitude: 122.2591, kCGImagePropertyGPSLongitudeRef: "W"],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal: "2026:12:01 08:00:00"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Apple", kCGImagePropertyTIFFModel: "iPhone"],
        ]
        CGImageDestinationAddImage(destination, image, metadata as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }

    private func properties(of data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test func stripsLocationAndCameraMetadata() throws {
        let original = try cameraPhoto(width: 400, height: 300)
        #expect(try properties(of: original)[kCGImagePropertyGPSDictionary] != nil)

        let photo = try PhotoEncoder.encode(original)
        let encoded = try properties(of: photo.jpeg)
        #expect(encoded[kCGImagePropertyGPSDictionary] == nil)
        #expect((encoded[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifDateTimeOriginal] == nil)
        #expect((encoded[kCGImagePropertyTIFFDictionary] as? [CFString: Any])?[kCGImagePropertyTIFFModel] == nil)
        #expect(CGImageSourceGetType(CGImageSourceCreateWithData(photo.jpeg as CFData, nil)!) as String? == UTType.jpeg.identifier)
        #expect(photo.pixelWidth == 400 && photo.pixelHeight == 300)
    }

    @Test func capsTheLongEdge() throws {
        let photo = try PhotoEncoder.encode(cameraPhoto(width: 3000, height: 4000))
        #expect(photo.pixelHeight == 2048)
        #expect(photo.pixelWidth == 1536)
        let encoded = try properties(of: photo.jpeg)
        #expect(encoded[kCGImagePropertyPixelHeight] as? Int == 2048)
    }
}

@MainActor
struct ReportPhotoTests {
    let directory = temporaryDirectory()

    private func makeModel() -> AppModel {
        AppModel(catalog: TestCatalog.catalog, preferences: Preferences(defaults: UserDefaults(suiteName: "tests.\(UUID().uuidString)")!),
                 location: ReportsLocation(directory: directory), fixedToday: CalendarDate(year: 2026, month: 12, day: 5))
    }

    private func photoNames() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: ReportsLocation(directory: directory).attachmentsURL.path).sorted()
    }

    @Test func sendSavesThePhotosAndDeleteRemovesThem() async throws {
        let model = makeModel()
        let flow = ReportFlow(prefillBuildingID: "larkspur-house")
        flow.draft.problemID = "noHeat"
        #expect(!flow.draft.hasChanges)
        flow.draft.photos = [try PhotoEncoder.encode(blankJPEG()), try PhotoEncoder.encode(blankJPEG())]
        #expect(flow.draft.hasChanges)
        flow.draft.description = "No heat since Sunday."

        #expect(await flow.send(using: model))
        let report = try #require(model.reports.first)
        #expect(report.attachments.map(\.id) == flow.draft.photos.map(\.id))
        #expect(try photoNames() == report.attachments.map(\.fileName).sorted())
        let saved = try Data(contentsOf: model.photoURL(report.attachments[0]))
        #expect(saved == flow.draft.photos[0].jpeg)

        try await model.deleteReport(report.id)
        #expect(try photoNames().isEmpty)
    }

    @Test func pendingImportCountsAsAChangeAndHoldsSend() async throws {
        let model = makeModel()
        let flow = ReportFlow(prefillBuildingID: "larkspur-house")
        flow.draft.problemID = "noHeat"
        flow.photoImport = Task {}
        #expect(flow.hasChanges)
        flow.draft.description = "No heat since Sunday."

        #expect(await !flow.send(using: model))
        #expect(model.reports.isEmpty)
        flow.cancelPhotoImport()
        #expect(await flow.send(using: model))
    }

    private func blankJPEG() throws -> Data {
        let context = try #require(CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0,
                                             space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let output = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try #require(context.makeImage()), nil)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }
}
