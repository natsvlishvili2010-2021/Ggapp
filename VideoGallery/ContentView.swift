import SwiftUI
import PhotosUI
import AVKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var library: VideoLibrary
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var playerVideo: GalleryVideo?
    @State private var searchText = ""
    @State private var isImporting = false
    @State private var errorMessage: String?

    private var filteredVideos: [GalleryVideo] {
        guard !searchText.isEmpty else { return library.videos }
        return library.videos.filter { $0.filename.localizedCaseInsensitiveContains(searchText) }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if library.videos.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(filteredVideos) { video in
                                VideoTile(video: video) {
                                    playerVideo = video
                                } onDelete: {
                                    library.delete(video)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 28)
                    }
                }

                if isImporting {
                    ProgressView("Importing video…")
                        .padding(20)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .navigationTitle("Video Gallery")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    PhotosPicker(selection: $selectedItems, maxSelectionCount: 20,
                                 matching: .videos, photoLibrary: .shared()) {
                        Image(systemName: "plus")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .frame(width: 38, height: 38)
                            .background(Color.white, in: Circle())
                    }
                    .accessibilityLabel("Import videos")
                }
            }
            .searchable(text: $searchText, prompt: "Search videos")
            .onChange(of: selectedItems) { _, items in
                Task { await importSelected(items) }
            }
            .fullScreenCover(item: $playerVideo) { video in
                VideoPlayerScreen(video: video)
            }
            .alert("Import problem", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "Please try again.")
            }
        }
        .tint(.white)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "play.rectangle.on.rectangle")
                .font(.system(size: 58, weight: .light))
                .foregroundStyle(.white.opacity(0.8))
            Text("Your video library")
                .font(.title2.bold())
            Text("Import videos from your photo library to see them here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            PhotosPicker(selection: $selectedItems, maxSelectionCount: 20,
                         matching: .videos, photoLibrary: .shared()) {
                Label("Add videos", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
                    .background(.white, in: Capsule())
            }
        }
    }

    @MainActor
    private func importSelected(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        isImporting = true
        defer {
            isImporting = false
            selectedItems = []
        }

        for item in items {
            do {
                guard let movie = try await item.loadTransferable(type: ImportedMovie.self) else {
                    continue
                }
                try library.importVideo(from: movie.url)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

private struct ImportedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension(received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: destination)
            return ImportedMovie(url: destination)
        }
    }
}

private struct VideoTile: View {
    let video: GalleryVideo
    let onPlay: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onPlay) {
            ZStack(alignment: .bottomLeading) {
                VideoThumbnail(url: video.url)
                    .frame(height: 132)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .background(Color(white: 0.13))

                LinearGradient(colors: [.clear, .black.opacity(0.75)],
                               startPoint: .center, endPoint: .bottom)
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Text(video.dateAdded.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(9)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(alignment: .topTrailing) {
                Menu {
                    Button(role: .destructive, action: onDelete) {
                        Label("Delete from gallery", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(9)
                        .background(.black.opacity(0.55), in: Circle())
                        .padding(7)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private struct VideoThumbnail: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Image(systemName: "video.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .task {
            let asset = AVURLAsset(url: url)
            if let cgImage = try? await AVAssetImageGenerator(asset: asset)
                .image(at: CMTime(seconds: 1, preferredTimescale: 600)).image {
                image = UIImage(cgImage: cgImage)
            }
        }
    }
}

private struct VideoPlayerScreen: View {
    let video: GalleryVideo
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let player {
                VideoPlayer(player: player).ignoresSafeArea()
            } else {
                ProgressView().tint(.white)
            }
            Button {
                player?.pause()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(.black.opacity(0.6), in: Circle())
            }
            .padding(.top, 18)
            .padding(.trailing, 18)
        }
        .task {
            let newPlayer = AVPlayer(url: video.url)
            player = newPlayer
            newPlayer.play()
        }
        .onDisappear { player?.pause() }
    }
}
