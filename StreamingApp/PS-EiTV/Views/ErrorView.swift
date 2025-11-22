import SwiftUI

struct ErrorView: View {
    let errorMessage: String?
    let onRetry: () -> Void
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.yellow)
                    .font(.system(size: 50))
                
                Text("Algo deu errado")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(errorMessage ?? "Erro ao carregar o vídeo")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                
                Button(action: onRetry) {
                    Text("Tentar novamente")
                        .foregroundColor(.white)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
                .padding(.top, 10)
            }
            .padding()
            .background(Color.black.opacity(0.7))
            .cornerRadius(16)
            .padding(40)
        }
    }
}
