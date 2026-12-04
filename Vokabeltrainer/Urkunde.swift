import SwiftUI

/// Die "Urkunde" am Ende eines Vokabeltests: Note im Ring, lateinisches Urteil und Punkte.
/// Farbe, Symbol und Animation richten sich nach der Note.
struct UrkundeView: View {
    let note: Int
    let prozent: Int
    let punkte: Int
    let moeglichePunkte: Int
    /// Eine zusätzliche Zeile, z. B. bei einem vorzeitig beendeten Test.
    var hinweis: String?

    /// Wird beim Erscheinen auf true gesetzt und startet damit die Animation.
    @State private var eingeblendet = false

    private var farbe: Color {
        notenFarbe(note)
    }

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 40))
                .foregroundStyle(farbe)
                .symbolEffect(.bounce, value: eingeblendet)

            HStack(spacing: 12) {
                // Lorbeer gibt es nur für die Noten 1 bis 3.
                if note <= 3 {
                    lorbeer("laurel.leading")
                }
                notenRing
                if note <= 3 {
                    lorbeer("laurel.trailing")
                }
            }

            Text(urteil.latein)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(farbe)
            Text("\(urteil.deutsch) · \(notenName(note))")
                .font(.headline)
            Text("\(prozent) % · \(punkte) von \(moeglichePunkte) Punkten")
                .foregroundStyle(.secondary)
            if let hinweis {
                Text(hinweis)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .scaleEffect(eingeblendet ? 1 : 0.7)
        .opacity(eingeblendet ? 1 : 0)
        .padding(24)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: [farbe.opacity(0.28), farbe.opacity(0.08)],
                                     startPoint: .top, endPoint: .bottom))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(farbe.opacity(0.5), lineWidth: 2)
        }
        .overlay {
            // Bei einer 1 oder 2 regnet es Konfetti.
            if note <= 2 {
                Konfetti()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.4)) {
                eingeblendet = true
            }
        }
    }

    /// Der Ring füllt sich bis zum erreichten Prozentwert, in der Mitte steht die Note.
    private var notenRing: some View {
        ZStack {
            Circle()
                .stroke(farbe.opacity(0.2), lineWidth: 10)
            Circle()
                .trim(from: 0, to: eingeblendet ? Double(prozent) / 100 : 0)
                .stroke(farbe, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 1.4).delay(0.3), value: eingeblendet)
            VStack(spacing: -4) {
                Text("Note")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(note)")
                    .font(.system(size: 56, weight: .bold, design: .serif))
                    .foregroundStyle(farbe)
            }
        }
        .frame(width: 124, height: 124)
    }

    private func lorbeer(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 72, weight: .light))
            .foregroundStyle(farbe.opacity(0.8))
    }

    private var symbol: String {
        switch note {
        case 1: return "trophy.fill"
        case 2: return "medal.fill"
        case 3: return "rosette"
        case 4: return "checkmark.seal.fill"
        default: return "book.fill"
        }
    }

    /// Das Urteil auf Latein, angelehnt an die Noten auf Urkunden.
    private var urteil: Spruch {
        switch note {
        case 1: return Spruch(latein: "Summā cum laude!", deutsch: "Mit höchstem Lob")
        case 2: return Spruch(latein: "Magnā cum laude!", deutsch: "Mit großem Lob")
        case 3: return Spruch(latein: "Cum laude.", deutsch: "Mit Lob")
        case 4: return Spruch(latein: "Rīte.", deutsch: "Bestanden")
        case 5: return Spruch(latein: "Nōn sufficit.", deutsch: "Das reicht nicht")
        default: return Spruch(latein: "Ad librōs!", deutsch: "An die Bücher!")
        }
    }
}

/// Bunte Schnipsel, die einmal von oben nach unten durch die Ansicht fallen.
struct Konfetti: View {
    struct Schnipsel: Identifiable {
        let id: Int
        let x = Double.random(in: 0...1)
        let verzoegerung = Double.random(in: 0...0.9)
        let dauer = Double.random(in: 1.8...3.2)
        let drehung = Double.random(in: 180...720)
        let farbe = [Color.red, .orange, .yellow, .green, .blue, .purple].randomElement()!
    }

    @State private var schnipsel = (0..<36).map { Schnipsel(id: $0) }
    @State private var faellt = false

    var body: some View {
        GeometryReader { flaeche in
            ForEach(schnipsel) { teil in
                RoundedRectangle(cornerRadius: 2)
                    .fill(teil.farbe)
                    .frame(width: 7, height: 12)
                    .rotationEffect(.degrees(faellt ? teil.drehung : 0))
                    .position(x: teil.x * flaeche.size.width,
                              y: faellt ? flaeche.size.height + 20 : -20)
                    .animation(.easeIn(duration: teil.dauer).delay(teil.verzoegerung), value: faellt)
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            faellt = true
        }
    }
}

#Preview {
    UrkundeView(note: 1, prozent: 95, punkte: 38, moeglichePunkte: 40)
        .padding()
}
