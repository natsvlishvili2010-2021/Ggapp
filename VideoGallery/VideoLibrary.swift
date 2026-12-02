import Foundation
import SwiftUI
import Photos

struct GalleryVideo: Identifiable, Codable, Equatable {
    let id: UUID
    var filename: String
    var dateAdded: Date

    var url: URL {
        VideoLibrary.videosDirectory.appendingPathComponent(filename)
    }
}

@MainActor
final class VideoLibrary: ObservableObject {
    @Published private(set) var videos: [GalleryVideo] = []

    static let videosDirectory: URL = {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let directory = base.appendingPathComponent("GalleryVideos", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }()

    private var indexURL: URL {
        Self.videosDirectory.appendingPathComponent("videos.json")
    }

    init() { loadIndex() }

    func importVideo(from sourceURL: URL) throws {
        let access = sourceURL.startAccessingSecurityScopedResource()
        defer { if access { sourceURL.stopAccessingSecurityScopedResource() } }

        let ext = sourceURL.pathExtension.isEmpty ? "mov" : sourceURL.pathExtension
        let name = "\(UUID().uuidString).\(ext)"
        let destination = Self.videosDirectory.appendingPathComponent(name)
        try FileManager.default.copyItem(at: sourceURL, to: destination)

        let item = GalleryVideo(id: UUID(), filename: name, dateAdded: Date())
        videos.insert(item, at: 0)
        saveIndex()
    }

    func delete(_ video: GalleryVideo) {
        try? FileManager.default.removeItem(at: video.url)
        videos.removeAll { $0.id == video.id }
        saveIndex()
    }

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL),
              let saved = try? JSONDecoder().decode([GalleryVideo].self, from: data) else {
            videos = []
            return
        }
        videos = saved.filter { FileManager.default.fileExists(atPath: $0.url.path) }
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(videos) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}
