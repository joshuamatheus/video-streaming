import Foundation

struct Video: Identifiable {
    let id = UUID()
    let title: String?
    let description: String?
    let hlsURL: String
    let thumbnailURL: String?
}
