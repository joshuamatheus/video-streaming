import SwiftUI
import AVFoundation

func asTimeString(time: Double, style: DateComponentsFormatter.UnitsStyle) -> String {
    let formatter = DateComponentsFormatter()
    formatter.allowedUnits = [.minute, .second]
    formatter.unitsStyle = style
    formatter.zeroFormattingBehavior = .pad
    return formatter.string(from: time) ?? "0:00"
}

struct HomeView: View {
    @ObservedObject var viewModel = VideoViewModel()
    @ObservedObject var videoController = VideoController()
    @State private var activeFillColor: Color = .blue
    @State private var fillColor: Color = .white
    @State private var emptyColor: Color = .gray.opacity(0.5)
    @State private var currentTimeFormatted: String = "0:00"
    @State private var durationFormatted: String = "0:00"
    @State private var showControls: Bool = false
    @State private var buttonTimer: Timer?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if videoController.hasError {
                    ErrorView(
                        errorMessage: videoController.errorMessage,
                        onRetry: {
                            videoController.retryPlayback()
                        }
                    )
                } else if viewModel.currentVideo != nil {
                    PlayerView(videoController: videoController)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .onTapGesture {
                            withAnimation {
                                showControls.toggle()
                            }
                            if showControls {
                                startButtonTimer()
                            }
                        }
                }
                
                if videoController.isBuffering && viewModel.currentVideo != nil && !videoController.hasError {
                    LoadingView()
                }
                
                if showControls || videoController.isDragging {
                    ZStack {
                        Button(action: {
                            videoController.togglePlayPause()
                        }) {
                            Image(systemName: videoController.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .resizable()
                                .frame(width: 60, height: 60)
                                .foregroundColor(.white)
                                .shadow(radius: 5)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        
                        VStack {
                            Spacer()
                            
                            VStack(spacing: 5) {
                                if videoController.duration > 0 {
                                    VideoProgressSlider(
                                        value: $videoController.currentTime,
                                        inRange: 0...(max(videoController.duration, 0.01)),
                                        activeFillColor: activeFillColor,
                                        fillColor: fillColor,
                                        emptyColor: emptyColor,
                                        height: 10,
                                        isDragging: $videoController.isDragging,
                                        scrubbedTime: $videoController.scrubbedTime,
                                        onEditingChanged: { editing in
                                            if editing {
                                                videoController.startDragging()
                                            } else {
                                                videoController.stopDragging()
                                            }
                                        }
                                    )
                                    .padding(.horizontal)
                                }
                                
                                HStack {
                                    Text(currentTimeFormatted)
                                        .font(.caption)
                                        .foregroundColor(.white)
                                    
                                    Spacer()
                                    
                                    Text(durationFormatted)
                                        .font(.caption)
                                        .foregroundColor(.white)
                                }
                                .padding(.horizontal)
                            }
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.4))
                        }
                    }
                    .transition(.opacity)
                    .padding(.bottom, 20)
                }
            }
        }
        .onAppear {
            viewModel.loadVideo()
            videoController.setupPlayer()
            showControls = true
            startButtonTimer()
        }
        .onChange(of: videoController.currentTime) { newTime in
            if videoController.currentTime.isFinite && !videoController.currentTime.isNaN {
                currentTimeFormatted = asTimeString(time: videoController.currentTime, style: .positional)
            }
        }
        .onChange(of: videoController.duration) { newDuration in
            if videoController.duration.isFinite && !videoController.duration.isNaN {
                durationFormatted = asTimeString(time: videoController.duration, style: .positional)
            }
        }
        .edgesIgnoringSafeArea(.all)
        .preferredColorScheme(.dark)
    }
    
    func startButtonTimer() {
        buttonTimer?.invalidate()
        buttonTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: false) { _ in
            withAnimation {
                if !videoController.isDragging {
                    showControls = false
                }
            }
        }
    }
}

#Preview {
    HomeView()
}
