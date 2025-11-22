import SwiftUI
import AVFoundation

struct VideoProgressSlider<T: BinaryFloatingPoint>: View {
    @Binding var value: T
    let inRange: ClosedRange<T>
    let activeFillColor: Color
    let fillColor: Color
    let emptyColor: Color
    let height: CGFloat
    @Binding var isDragging: Bool
    @Binding var scrubbedTime: Double?
    let onEditingChanged: (Bool) -> Void

    @State private var localProgress: T = 0
    @GestureState private var isActive: Bool = false
    @State private var thumbPosition: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(emptyColor)
                    .frame(height: height)
                
                Capsule()
                    .fill(isActive ? activeFillColor : fillColor)
                    .frame(width: max(thumbPosition, 0), height: height)
                
                Circle()
                    .fill(Color.white)
                    .frame(width: isActive ? height * 2 : height * 1.5,
                           height: isActive ? height * 2 : height * 1.5)
                    .position(x: thumbPosition, y: height / 2)
                    .shadow(radius: 2)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isActive) { _, state, _ in
                        state = true
                    }
                    .onChanged { gesture in
                        onEditingChanged(true)
                        
                        let dragLocation = gesture.location.x
                        let clampedPosition = min(max(dragLocation, 0), geometry.size.width)
                        thumbPosition = clampedPosition
                        
                        let percentage = T(clampedPosition / geometry.size.width)
                        localProgress = percentage
                        
                        let timeValue = inRange.lowerBound + (percentage * (inRange.upperBound - inRange.lowerBound))
                        scrubbedTime = Double(timeValue)
                    }
                    .onEnded { _ in
                        let timeValue = inRange.lowerBound + (localProgress * (inRange.upperBound - inRange.lowerBound))
                        scrubbedTime = Double(timeValue)
                        onEditingChanged(false)
                    }
            )
            .onAppear {
                updateThumbPosition(geometry: geometry)
            }
            .onChange(of: value) { newValue in
                if !isActive {
                    updateProgress(from: newValue)
                    updateThumbPosition(geometry: geometry)
                }
            }
            .animation(.interactiveSpring(), value: isActive)
        }
        .frame(height: isActive ? height * 2.5 : height * 2)
    }
    
    private func updateProgress(from newValue: T) {
        let range = inRange.upperBound - inRange.lowerBound
        if range > 0 {
            let correctedValue = newValue - inRange.lowerBound
            localProgress = correctedValue / range
        }
    }
    
    private func updateThumbPosition(geometry: GeometryProxy) {
        thumbPosition = CGFloat(localProgress) * geometry.size.width
    }
}
