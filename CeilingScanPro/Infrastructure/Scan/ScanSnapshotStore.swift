import Foundation
import UIKit

enum ScanSnapshotStoreError: Error {
    case failedToEncodeImage
}

@MainActor
final class ScanSnapshotStore {
    static let shared = ScanSnapshotStore()

    private let fileManager: FileManager

    init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    func save(image: UIImage, for projectID: UUID) throws -> String {
        let directory = try snapshotsDirectory()
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withDashSeparatorInDate, .withColonSeparatorInTime]
        let timestamp = formatter.string(from: .now).replacingOccurrences(of: ":", with: "-")
        let url = directory.appendingPathComponent("capture-\(projectID.uuidString)-\(timestamp).jpg")

        guard let data = image.jpegData(compressionQuality: 0.88) else {
            throw ScanSnapshotStoreError.failedToEncodeImage
        }

        try data.write(to: url, options: .atomic)
        return url.path
    }

    private func snapshotsDirectory() throws -> URL {
        let baseURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = baseURL.appendingPathComponent("CaptureSnapshots", isDirectory: true)

        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }

        return directory
    }
}
