import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Data spec 10.2: a picked photo, downsampled and re-encoded as JPEG with no metadata.
struct EncodedPhoto: Sendable, Identifiable {
    let id: UUID
    let jpeg: Data
    let pixelWidth: Int
    let pixelHeight: Int
}

enum PhotoEncoder {
    static let maxPerReport = 3
    static let maxPixelSize = 2048
    static let jpegQuality = 0.8

    /// Applies the photo's orientation, caps the long edge, and writes only the pixels, so GPS and EXIF are dropped.
    static func encode(_ data: Data) throws -> EncodedPhoto {
        guard let image = downsampled(CGImageSourceCreateWithData(data as CFData, nil), maxPixelSize: maxPixelSize) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: jpegQuality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
        return EncodedPhoto(id: UUID(), jpeg: output as Data, pixelWidth: image.width, pixelHeight: image.height)
    }

    static func thumbnail(of data: Data, maxPixelSize: Int) -> CGImage? {
        downsampled(CGImageSourceCreateWithData(data as CFData, nil), maxPixelSize: maxPixelSize)
    }

    static func thumbnail(at url: URL, maxPixelSize: Int) -> CGImage? {
        downsampled(CGImageSourceCreateWithURL(url as CFURL, nil), maxPixelSize: maxPixelSize)
    }

    private static func downsampled(_ source: CGImageSource?, maxPixelSize: Int) -> CGImage? {
        guard let source else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
