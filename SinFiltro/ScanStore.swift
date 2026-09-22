import Foundation
import UIKit

/// On-device persistence for scans: each scan is a folder with the photo and
/// its report JSON, under Application Support. Nothing ever leaves the device.
struct ScanStore {
    private let fileManager = FileManager.default
    private let rootURL: URL

    init(rootURL: URL? = nil) {
        if let rootURL {
            self.rootURL = rootURL
        } else {
            let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            self.rootURL = base.appendingPathComponent("SinFiltro/Scans", isDirectory: true)
        }
        try? fileManager.createDirectory(at: self.rootURL, withIntermediateDirectories: true)
    }

    // MARK: - Listing

    func loadAll() -> [ScanRecord] {
        guard let folders = try? fileManager.contentsOfDirectory(
            at: rootURL, includingPropertiesForKeys: [.creationDateKey]
        ) else { return [] }
        return folders
            .filter { $0.hasDirectoryPath }
            .compactMap(loadRecord)
            .sorted { $0.createdAt > $1.createdAt }
    }

    private func scanFolder(_ id: UUID) -> URL {
        rootURL.appendingPathComponent(id.uuidString, isDirectory: true)
    }

    private func loadRecord(from folder: URL) -> ScanRecord? {
        let reportURL = folder.appendingPathComponent("report.json")
        guard let data = try? Data(contentsOf: reportURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let record = try? decoder.decode(ScanRecord.self, from: data) else { return nil }
        return record
    }

    // MARK: - Photo access

    func photoURL(for record: ScanRecord) -> URL {
        scanFolder(record.id).appendingPathComponent("photo.jpg")
    }

    func loadPhoto(for record: ScanRecord) -> UIImage? {
        UIImage(contentsOfFile: photoURL(for: record).path)
    }

    // MARK: - Writing

    /// Saves a fresh photo and creates its record with no report yet
    /// (analysis pending).
    func createScan(image: UIImage, source: ScanSource) throws -> ScanRecord {
        let id = UUID()
        let folder = scanFolder(id)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

        guard let data = normalizedJPEGData(image) else {
            throw ScanStoreError.couldNotEncodeImage
        }
        try data.write(to: photoURL(for: ScanRecord(id: id, createdAt: Date(), source: source)))

        var record = ScanRecord(id: id, createdAt: Date(), source: source)
        record.report = nil
        try persist(record)
        return record
    }

    func persist(_ record: ScanRecord) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(record)
        try data.write(to: scanFolder(record.id).appendingPathComponent("report.json"), options: .atomic)
    }

    func delete(_ record: ScanRecord) {
        try? fileManager.removeItem(at: scanFolder(record.id))
    }

    /// Re-encodes to a bounded JPEG so gallery memory stays reasonable on
    /// large camera photos and library originals alike.
    private func normalizedJPEGData(_ image: UIImage) -> Data? {
        let maxDimension: CGFloat = 1600
        let size = image.size
        let longest = max(size.width, size.height)
        var target = image
        if longest > maxDimension {
            let scale = maxDimension / longest
            let newSize = CGSize(width: size.width * scale, height: size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: newSize)
            target = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: newSize))
            }
        }
        return target.jpegData(compressionQuality: 0.85)
    }
}

enum ScanStoreError: Error {
    case couldNotEncodeImage
}

