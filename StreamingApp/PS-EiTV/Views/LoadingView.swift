import SwiftUI

struct LoadingView: View {
    @State private var isAnimating = false
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                Circle()
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [Color.blue.opacity(0.3), Color.blue]),
                            center: .center
                        ),
                        lineWidth: 8
                    )
                    .frame(width: 70, height: 70)
                    .rotationEffect(Angle(degrees: isAnimating ? 360 : 0))
                    .animation(
                        Animation.linear(duration: 1.5)
                            .repeatForever(autoreverses: false),
                        value: isAnimating
                    )
                
                Text("Carregando...")
                    .font(.headline)
                    .foregroundColor(.white)
                    .shadow(radius: 2)
            }
            .padding(25)
            .background(Color.black.opacity(0.7))
            .cornerRadius(15)
            .onAppear {
                isAnimating = true
            }
        }
    }
}

#Preview {
    LoadingView()
}
