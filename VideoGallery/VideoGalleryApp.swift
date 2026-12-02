import SwiftUI

@main
struct VideoGalleryApp: App {
    @StateObject private var library = VideoLibrary()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .preferredColorScheme(.dark)
        }
    }
}
