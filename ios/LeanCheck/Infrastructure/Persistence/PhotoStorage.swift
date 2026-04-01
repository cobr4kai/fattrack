import Foundation
import UIKit

struct PhotoStorage {
    private let fileManager = FileManager.default

    func prepareForLaunch() {
        do {
            let storageURL = try storageRoot()
            try excludeFromBackup(storageURL)
            try excludeFromBackup(trashRoot())
            try cleanupPendingDeletes()
        } catch {
            assertionFailure("LeanCheck could not prepare photo storage: \(error.localizedDescription)")
        }
    }

    func save(image: UIImage, entryID: UUID, pose: PhotoPose) throws -> String {
        let directory = try entryDirectory(for: entryID, createIfNeeded: true)
        let fileURL = directory.appending(path: "\(pose.rawValue).jpg")

        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw CocoaError(.fileWriteUnknown)
        }

        try data.write(to: fileURL, options: .atomic)
        try excludeFromBackup(directory)
        try excludeFromBackup(fileURL)
        return relativePath(for: fileURL)
    }

    func image(for relativePath: String) -> UIImage? {
        guard let root = try? storageRoot() else {
            return nil
        }

        let url = root.appending(path: relativePath)
        guard let data = try? Data(contentsOf: url) else {
            return nil
        }
        return UIImage(data: data)
    }

    func delete(relativePaths: [String]) throws {
        let root = try storageRoot()

        for path in relativePaths {
            let url = root.appending(path: path)
            if fileManager.fileExists(atPath: url.path) {
                try fileManager.removeItem(at: url)
            }
        }
    }

    func prepareDelete(entryID: UUID) throws -> PendingEntryDeletion? {
        let originalURL = try entryDirectory(for: entryID, createIfNeeded: false)
        guard fileManager.fileExists(atPath: originalURL.path) else {
            return nil
        }

        let trashURL = try trashRoot().appending(path: "\(entryID.uuidString)-\(UUID().uuidString)")
        try fileManager.moveItem(at: originalURL, to: trashURL)
        try excludeFromBackup(trashURL)
        return PendingEntryDeletion(originalURL: originalURL, trashURL: trashURL, fileManager: fileManager)
    }

    func removeEntryDirectory(entryID: UUID) throws {
        let url = try entryDirectory(for: entryID, createIfNeeded: false)
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
    }

    func cleanupPendingDeletes() throws {
        let trashURL = try trashRoot()
        let pendingURLs = try fileManager.contentsOfDirectory(
            at: trashURL,
            includingPropertiesForKeys: nil
        )

        for pendingURL in pendingURLs where fileManager.fileExists(atPath: pendingURL.path) {
            try fileManager.removeItem(at: pendingURL)
        }
    }

    private func entryDirectory(for entryID: UUID, createIfNeeded: Bool) throws -> URL {
        let url = try storageRoot().appending(path: entryID.uuidString)
        if createIfNeeded {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    private func relativePath(for absoluteURL: URL) -> String {
        let rootPath = (try? storageRoot().path) ?? ""
        return absoluteURL.path.replacingOccurrences(of: rootPath + "/", with: "")
    }

    private func storageRoot() throws -> URL {
        let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = baseURL.appending(path: "Entries")

        if !fileManager.fileExists(atPath: url.path) {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }

        return url
    }

    private func trashRoot() throws -> URL {
        let url = try storageRoot().appending(path: ".trash")
        if !fileManager.fileExists(atPath: url.path) {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    private func excludeFromBackup(_ url: URL) throws {
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true

        var mutableURL = url
        try mutableURL.setResourceValues(resourceValues)
    }
}

struct PendingEntryDeletion {
    fileprivate let originalURL: URL
    fileprivate let trashURL: URL
    fileprivate let fileManager: FileManager

    func commit() throws {
        if fileManager.fileExists(atPath: trashURL.path) {
            try fileManager.removeItem(at: trashURL)
        }
    }

    func restore() throws {
        guard fileManager.fileExists(atPath: trashURL.path) else {
            return
        }

        if fileManager.fileExists(atPath: originalURL.path) {
            try fileManager.removeItem(at: originalURL)
        }

        try fileManager.moveItem(at: trashURL, to: originalURL)
    }
}
