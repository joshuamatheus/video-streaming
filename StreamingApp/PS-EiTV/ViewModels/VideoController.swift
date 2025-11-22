import SwiftUI
import AVFoundation
import Combine

class VideoController: NSObject, ObservableObject {
    @Published var videoURL: String = "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8"
    @Published var volume: Float = 0.5
    @Published var hasError: Bool = false
    @Published var errorMessage: String?
    @Published var isDragging: Bool = false
    @Published var scrubbedTime: Double? = nil
    @Published var isBuffering: Bool = false {
        didSet {
            if isBuffering {
                startBufferingTimer()
            } else {
                stopBufferingTimer()
            }
        }
    }
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var isPlaying: Bool = false {
        didSet {
            if isPlaying {
                player?.play()
            } else {
                player?.pause()
            }
        }
    }
    @Published var metadataLoaded: Bool = false
    var player: AVPlayer?
    var playerLayer: AVPlayerLayer?
    var lastPlaybackTime: TimeInterval = 0
    private var timeOfLastPlaybackChange: Date?
    private var bufferObserverToken: NSKeyValueObservation?
    private var timeControlStatusObserverToken: NSKeyValueObservation?
    private var timeObserverToken: Any?
    private var bufferingTimer: Timer?
    private let maxBufferingTime: TimeInterval = 10.0
    
    func setupPlayer() {
        hasError = false
        errorMessage = nil
        
        guard let url = URL(string: videoURL) else {
            handleError("URL de vídeo inválida")
            return
        }

        player = AVPlayer(url: url)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.videoGravity = .resizeAspectFill

        player?.currentItem?.addObserver(self, forKeyPath: #keyPath(AVPlayerItem.status), options: [.new, .initial], context: nil)
        player?.currentItem?.addObserver(self, forKeyPath: #keyPath(AVPlayerItem.duration), options: [.new, .initial], context: nil)

        let interval = CMTime(seconds: 0.1, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserverToken = player?.addPeriodicTimeObserver(forInterval: interval, queue: DispatchQueue.main) { [weak self] time in
            guard let self = self, !self.isDragging else { return }
            self.currentTime = CMTimeGetSeconds(time)
        }
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerItemDidFail),
            name: .AVPlayerItemFailedToPlayToEndTime,
            object: player?.currentItem
        )
        
        configureBufferingObserver()
    }
    
    func seekToTime(_ time: Double) {
        isBuffering = true
        
        let targetTime = CMTime(seconds: time, preferredTimescale: 600)
        player?.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
            if finished {
                DispatchQueue.main.async {
                    self?.currentTime = time
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        self?.updateBufferingState()
                    }
                }
            }
        }
    }

    func retryPlayback() {
        hasError = false
        errorMessage = nil
        isBuffering = false
        stopBufferingTimer()
        setupPlayer()
    }

    func togglePlayPause() {
        isPlaying.toggle()
    }
    
    func startDragging() {
        isDragging = true
        lastPlaybackTime = currentTime
        player?.pause()
    }

    func stopDragging() {
        if let scrubbedTime = scrubbedTime {
            isBuffering = true
            seekToTime(scrubbedTime)
            self.scrubbedTime = nil
        }
        
        isDragging = false
        
        if isPlaying {
            player?.play()
        }
    }
    
    private func handleError(_ message: String) {
        DispatchQueue.main.async {
            self.isBuffering = false
            self.hasError = true
            self.errorMessage = message
            self.isPlaying = false
        }
    }

    private func startBufferingTimer() {
        stopBufferingTimer()
        bufferingTimer = Timer.scheduledTimer(withTimeInterval: maxBufferingTime, repeats: false) { [weak self] _ in
            guard let self = self, self.isBuffering else { return }
            
            self.handleError("Não foi possível carregar o vídeo. Verifique sua conexão com a internet.")
        }
    }

    private func stopBufferingTimer() {
        bufferingTimer?.invalidate()
        bufferingTimer = nil
    }
    
    private func configureBufferingObserver() {
        if #available(iOS 10.0, *) {
            bufferObserverToken = player?.currentItem?.observe(\.isPlaybackLikelyToKeepUp, options: [.new, .old]) { [weak self] (_, change) in
                self?.updateBufferingState()
            }
            
            timeControlStatusObserverToken = player?.observe(\.timeControlStatus, options: [.new, .old]) { [weak self] (player, change) in
                DispatchQueue.main.async {
                    if player.timeControlStatus == .waitingToPlayAtSpecifiedRate {
                        self?.isBuffering = true
                    } else if player.timeControlStatus == .playing {
                        self?.isBuffering = false
                    }
                }
            }
        }
    }
    
    private func updateBufferingState() {
        DispatchQueue.main.async {
            if let playerItem = self.player?.currentItem {
                let newBufferingState = !playerItem.isPlaybackLikelyToKeepUp
                
                if self.isBuffering && !newBufferingState && self.hasError {
                    if self.errorMessage?.contains("internet") == true {
                        self.hasError = false
                        self.errorMessage = nil
                        
                        if self.isPlaying {
                            self.player?.play()
                        }
                    }
                }
                
                self.isBuffering = newBufferingState
                
                if self.isBuffering && playerItem.isPlaybackBufferFull {
                    self.stopBufferingTimer()
                    self.startBufferingTimer()
                }
            }
        }
    }
    
    @objc private func playerItemDidFail(_ notification: Notification) {
        if let error = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error {
            handleError("Erro durante a reprodução: \(error.localizedDescription)")
        } else {
            handleError("Ocorreu um erro durante a reprodução do vídeo")
        }
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == #keyPath(AVPlayerItem.status) {
            let status: AVPlayerItem.Status

            if let statusNumber = change?[.newKey] as? NSNumber {
                status = AVPlayerItem.Status(rawValue: statusNumber.intValue) ?? .unknown
            } else {
                status = .unknown
            }

            switch status {
            case .readyToPlay:
                DispatchQueue.main.async {
                    self.metadataLoaded = true
                    self.isPlaying = true
                }
            case .failed:
                let error = player?.currentItem?.error?.localizedDescription ?? "Erro desconhecido"
                handleError("Falha ao carregar o vídeo: \(error)")
            case .unknown:
                print("Status desconhecido")
            @unknown default:
                fatalError()
            }
        } else if keyPath == #keyPath(AVPlayerItem.duration) {
            if let newDuration = player?.currentItem?.duration.seconds, newDuration.isFinite && !newDuration.isNaN {
                DispatchQueue.main.async {
                    self.duration = newDuration
                }
            }
        }
    }

    deinit {
        player?.currentItem?.removeObserver(self, forKeyPath: #keyPath(AVPlayerItem.status))
        player?.currentItem?.removeObserver(self, forKeyPath: #keyPath(AVPlayerItem.duration))
        
        if let token = timeObserverToken {
            player?.removeTimeObserver(token)
            timeObserverToken = nil
        }
        NotificationCenter.default.removeObserver(self)
        
        bufferObserverToken?.invalidate()
        timeControlStatusObserverToken?.invalidate()
        
        stopBufferingTimer()
    }
}
