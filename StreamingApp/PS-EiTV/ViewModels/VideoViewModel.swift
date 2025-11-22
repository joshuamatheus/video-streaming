import SwiftUI
import Combine

class VideoViewModel: ObservableObject {
    @Published var currentVideo: Video?

    init() {
        loadVideo()
    }

    func loadVideo() {
        let hlsURL = "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"
        let video = Video(title: nil, description: nil, hlsURL: hlsURL, thumbnailURL: nil)
        self.currentVideo = video
    }
}
