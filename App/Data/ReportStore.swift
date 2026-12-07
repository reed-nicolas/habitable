import Foundation
import os

/// Data spec 10.2: the reports file and its attachments folder, excluded from backup.
struct ReportsLocation: Sendable {
    let directory: URL

    static var applicationSupport: ReportsLocation {
        ReportsLocation(directory: URL.applicationSupportDirectory.appending(path: "PH101SustainableHousing", directoryHint: .isDirectory))
    }

    var fileURL: URL { directory.appending(path: "reports.json") }
    var attachmentsURL: URL { directory.appending(path: "Attachments", directoryHint: .isDirectory) }

    func load() throws -> ReportsFile {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return ReportsFile() }
        return try Self.decoder.decode(ReportsFile.self, from: Data(contentsOf: fileURL))
    }

    /// An atomic write, so a failure leaves the old index in place.
    func save(_ file: ReportsFile) throws {
        try prepareDirectory()
        try Self.encoder.encode(file).write(to: fileURL, options: .atomic)
    }

    func writeAttachments(_ files: [String: Data]) throws {
        guard !files.isEmpty else { return }
        try prepareDirectory()
        try FileManager.default.createDirectory(at: attachmentsURL, withIntermediateDirectories: true)
        for (name, data) in files {
            try data.write(to: attachmentsURL.appending(path: name), options: .atomic)
        }
    }

    func attachmentURL(_ attachment: Attachment) -> URL {
        attachmentsURL.appending(path: attachment.fileName)
    }

    /// Tries each file on its own; one that stays behind is unreferenced, so the next launch sweep removes it.
    func removeAttachments(named names: some Sequence<String>) {
        for name in names {
            remove(attachmentsURL.appending(path: name))
        }
    }

    func deleteAll() throws {
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try FileManager.default.removeItem(at: directory)
    }

    /// Deletes attachment files the index doesn't reference.
    func removeUnreferencedAttachments(in file: ReportsFile) throws {
        guard FileManager.default.fileExists(atPath: attachmentsURL.path) else { return }
        let referenced = file.attachmentFileNames
        for name in try FileManager.default.contentsOfDirectory(atPath: attachmentsURL.path) where !referenced.contains(name) {
            remove(attachmentsURL.appending(path: name))
        }
    }

    private func remove(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            Logger.app.error("Couldn't remove \(url.lastPathComponent): \(error)")
        }
    }

    /// Creates the folder and excludes it, and so everything in it, from backup.
    private func prepareDirectory() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var url = directory
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}

/// Owns the reports index and serializes every read-modify-write of it (data spec 10.2).
actor ReportStore {
    let location: ReportsLocation
    /// Nil until the index has been read successfully; writes and cleanup wait for that.
    private var index: ReportsFile?
    private var revision = 0

    /// A saved index. Callers awaiting the actor can resume out of order, so `revision` lets them drop a late, older result.
    struct Saved: Sendable {
        let revision: Int
        let file: ReportsFile
    }

    init(location: ReportsLocation, index: ReportsFile?) {
        self.location = location
        self.index = index
    }

    /// Writes the new attachment files, then the changed index, then removes the files it no longer references.
    /// On failure the new files are removed and nothing changes.
    func update(addingAttachments attachments: [String: Data] = [:], _ change: @Sendable (inout ReportsFile) -> Void) throws -> Saved {
        let previous = try currentIndex()
        var file = previous
        change(&file)
        do {
            try location.writeAttachments(attachments)
            try location.save(file)
        } catch {
            location.removeAttachments(named: attachments.keys)
            throw error
        }
        location.removeAttachments(named: previous.attachmentFileNames.subtracting(file.attachmentFileNames))
        return commit(file)
    }

    /// Replaces a saved letter. A letter deleted meanwhile stays deleted: nothing is written and the result is nil.
    func replace(_ letter: Letter) throws -> Saved? {
        var file = try currentIndex()
        guard let position = file.letters.firstIndex(where: { $0.id == letter.id }) else { return nil }
        file.letters[position] = letter
        try location.save(file)
        return commit(file)
    }

    private func commit(_ file: ReportsFile) -> Saved {
        index = file
        revision += 1
        return Saved(revision: revision, file: file)
    }

    /// Launch cleanup. Attachments are swept only after a successful read, against the current index.
    func removeUnreferencedAttachments() throws {
        guard let index else { return }
        try location.removeUnreferencedAttachments(in: index)
    }

    private func currentIndex() throws -> ReportsFile {
        if let index { return index }
        let file = try location.load()
        index = file
        return file
    }
}
