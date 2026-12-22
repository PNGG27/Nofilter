import ImageIO
import UIKit
import UniformTypeIdentifiers
import XCTest

@testable import Nofilter

/// §15 privacy contract: a location (GPS) embedded in a photo's metadata
/// must never appear in a shared report — the renderer redraws pixels on a
/// fresh canvas, so no source metadata can survive; this test pins that.
@MainActor
final class ShareImagePrivacyTests: XCTestCase {

    func testRenderedShareImageCarriesNoGPSMetadata() throws {
        let tagged = try Self.makeJPEGWithGPS()
        let photo = UIImage(data: tagged)
        XCTAssertNotNil(photo, "GPS-tagged fixture should decode")

        let shared = ReportImageRenderer.render(scan: nil, photo: photo)

        for (name, data) in [("jpeg", shared.jpegData(compressionQuality: 0.9)),
                             ("png", shared.pngData())] {
            let payload = try XCTUnwrap(data, "\(name) encoding should succeed")
            XCTAssertNil(Self.gpsDictionary(of: payload),
                         "shared \(name) must not carry a GPS dictionary")
            let exif = Self.exifDictionary(of: payload)
            XCTAssertNil(exif?["GPSAltitude"], "shared \(name) must not carry GPS EXIF")
        }
    }

    func testStrippedUploadCarriesNoMetadata() throws {
        let tagged = try Self.makeJPEGWithGPS()

        let upload = try XCTUnwrap(
            ExternalAIClient.metadataStrippedJPEG(from: tagged),
            "a decodable photo should re-encode"
        )
        XCTAssertNil(Self.gpsDictionary(of: upload), "upload must not carry GPS")
        // Re-encoding may write fresh minimal technical EXIF (dimensions,
        // color space) but never the source's personal metadata.
        let exif = Self.exifDictionary(of: upload) ?? [:]
        for personalKey in ["GPSAltitude", "GPSLatitude", "GPSLongitude",
                            "Software", "UserComment"] {
            XCTAssertNil(exif[personalKey], "upload must not carry \(personalKey)")
        }
        XCTAssertNotNil(UIImage(data: upload), "stripped upload must still decode")
    }

    func testStrippedUploadFailsClosedOnGarbage() {
        XCTAssertNil(
            ExternalAIClient.metadataStrippedJPEG(from: Data("not an image".utf8)),
            "undecodable data must not upload as-is"
        )
    }

    // MARK: helpers

    private static func makeJPEGWithGPS() throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10))
        let base = renderer.image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
        }
        let plain = try XCTUnwrap(base.jpegData(compressionQuality: 1.0))

        let mutable = NSMutableData()
        let destination = CGImageDestinationCreateWithData(
            mutable, UTType.jpeg.identifier as CFString, 1, nil
        )
        XCTAssertNotNil(destination, "destination should create")
        let source = CGImageSourceCreateWithData(plain as CFData, nil)
        XCTAssertNotNil(source, "source should create")
        let gps: [CFString: Any] = [
            kCGImagePropertyGPSLatitude: 40.4168,
            kCGImagePropertyGPSLatitudeRef: "N",
            kCGImagePropertyGPSLongitude: 3.7038,
            kCGImagePropertyGPSLongitudeRef: "W",
        ]
        CGImageDestinationAddImageFromSource(
            destination!, source!, 0,
            [kCGImagePropertyGPSDictionary: gps] as CFDictionary
        )
        XCTAssertTrue(CGImageDestinationFinalize(destination!), "finalize should succeed")
        return mutable as Data
    }

    private static func gpsDictionary(of data: Data) -> [String: Any]? {
        properties(of: data)?[kCGImagePropertyGPSDictionary] as? [String: Any]
    }

    private static func exifDictionary(of data: Data) -> [String: Any]? {
        properties(of: data)?[kCGImagePropertyExifDictionary] as? [String: Any]
    }

    private static func properties(of data: Data) -> [CFString: Any]? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
        else { return nil }
        return props as? [CFString: Any]
    }
}
