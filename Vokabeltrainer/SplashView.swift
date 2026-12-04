import SwiftUI

/// Der Startbildschirm: Logo und Titel erscheinen mit einer kleinen Animation.
/// ContentView blendet ihn nach kurzer Zeit von selbst wieder aus.
struct SplashView: View {
    /// Wird beim Erscheinen auf true gesetzt und startet damit die Animation.
    @State private var eingeblendet = false

    // Feste Farben passend zum Icon, unabhängig vom hellen oder dunklen Modus
    private let creme = Color(red: 0.98, green: 0.95, blue: 0.88)
    private let sand = Color(red: 0.91, green: 0.85, blue: 0.73)
    private let rot = Color(red: 0.62, green: 0.14, blue: 0.11)
    private let gruen = Color(red: 0.30, green: 0.45, blue: 0.20)

    var body: some View {
        ZStack {
            RadialGradient(colors: [creme, sand], center: .center, startRadius: 50, endRadius: 600)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 180, height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 40))
                    .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
                    .scaleEffect(eingeblendet ? 1 : 0.5)
                    .rotationEffect(.degrees(eingeblendet ? 0 : -15))

                Text("Ars Latina II")
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundStyle(rot)
                    .offset(y: eingeblendet ? 0 : 20)

                Text("WORTKUNDE")
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .tracking(8)
                    .foregroundStyle(gruen)

                Text("Repetītiō est māter studiōrum.")
                    .font(.system(size: 15, design: .serif))
                    .italic()
                    .foregroundStyle(rot.opacity(0.7))
                    .padding(.top, 12)
            }
            .opacity(eingeblendet ? 1 : 0)
            .padding()
        }
        .onAppear {
            withAnimation(.spring(duration: 0.9, bounce: 0.35)) {
                eingeblendet = true
            }
        }
    }
}

#Preview {
    SplashView()
}
