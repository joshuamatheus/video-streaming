import SwiftUI
import AVFoundation
import UIKit

struct PlayerView: UIViewRepresentable {
    @ObservedObject var videoController: VideoController
        
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.backgroundColor = .black
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        if let existingPlayerLayer = uiView.layer.sublayers?.first(where: { $0 is AVPlayerLayer }) {
            existingPlayerLayer.removeFromSuperlayer()
        }
        
        guard let playerLayer = videoController.playerLayer else { return }
        
        playerLayer.frame = uiView.bounds
        playerLayer.videoGravity = .resizeAspect
        uiView.layer.addSublayer(playerLayer)
    }
    
    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        uiView.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
    }
}
