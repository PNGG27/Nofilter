import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Reads creator-software hints from an image file's metadata (EXIF/TIFF/
/// XMP), used as weak context in the Origen row's detail. Read at import
/// time from the original data, before the store re-encodes.
enum MetadataHints {
    static func read(fileData: Data) -> [String] {
        guard let source = CGImageSourceCreateWithData(fileData as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        else { return [] }

        var hints: [String] = []
        if let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any],
           let software = tiff[kCGImagePropertyTIFFSoftware] as? String,
           !software.isEmpty {
            hints.append(software)
        }
        if let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let comment = exif[kCGImagePropertyExifUserComment] as? String,
           !comment.isEmpty, !hints.contains(comment) {
            hints.append(comment)
        }
        return hints
    }
}
