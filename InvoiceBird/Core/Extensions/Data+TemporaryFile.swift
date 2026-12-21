import Foundation

extension Data {
    /// Writes the data as `name` in the app's emptied temporary folder, so other apps get a sensible file name.
    func temporaryFile(named name: String) throws -> URL {
        let folder = URL.temporaryDirectory.appending(path: "Shared", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try write(to: url, options: .atomic)
        return url
    }
}
