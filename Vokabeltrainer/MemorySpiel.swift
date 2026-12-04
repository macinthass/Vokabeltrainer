import SwiftUI

/// Memory: Zu jedem lateinischen Wort gehört die Karte mit der deutschen Bedeutung.
struct MemorySpiel: View {
    @Environment(VokabelStore.self) private var store

    let vokabeln: [Vokabel]

    struct Karte: Identifiable {
        let id: Int
        let vokabelID: Int
        let text: String
        let istLatein: Bool
    }

    @State private var karten: [Karte] = []
    /// Die Nummern der gerade aufgedeckten Karten, höchstens zwei.
    @State private var offen: [Int] = []
    /// Die Vokabeln, deren Paar schon gefunden ist.
    @State private var gefunden: Set<Int> = []
    @State private var zuege = 0
    @State private var start = Date()
    @State private var dauer = 0

    // Für die Effekte
    /// Die Vokabel, deren Paar gerade eben gefunden wurde. Ihre Karten feiern kurz.
    @State private var geradeGefunden: Int?
    /// Wie oft jede Karte schon Teil eines falschen Paars war. Jede Erhöhung schüttelt die Karte einmal.
    @State private var schuettelZahl: [Int: Int] = [:]
    @State private var fehlversuche = 0
    /// Lob oder Tadel zum letzten Zug.
    @State private var meldung: Spruch?
    @State private var meldungIstLob = true

    private let rot = Color(red: 0.62, green: 0.17, blue: 0.13)
    private let gruen = Spiel.memory.farbe

    private var anzahlPaare: Int {
        karten.count / 2
    }

    private var fertig: Bool {
        !karten.isEmpty && gefunden.count == anzahlPaare
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("\(gefunden.count) von \(anzahlPaare) Paaren · \(zuege) Züge")
                    .foregroundStyle(.secondary)

                // Lob oder Tadel zum letzten Zug springt hier kurz auf.
                ZStack {
                    if let meldung {
                        Text(meldung.latein)
                            .font(.system(size: 26, weight: .bold, design: .serif))
                            .foregroundStyle(meldungIstLob ? .green : .red)
                            .id(zuege)
                            .transition(.scale(scale: 0.2).combined(with: .opacity))
                    }
                }
                .frame(height: 34)
                .animation(.spring(duration: 0.35, bounce: 0.6), value: zuege)

                if fertig {
                    SpielEnde(spruch: Spruch(latein: "Omnia repperistī!", deutsch: "Du hast alles gefunden!"),
                              ergebnis: "\(anzahlPaare) Paare in \(zuege) Zügen",
                              zusatz: "Zeit: \(zeitText(dauer)) Minuten",
                              farbe: gruen) {
                        mische()
                    }
                    .overlay {
                        Konfetti()
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(karten) { karte in
                        kartenAnsicht(karte)
                    }
                }
            }
            .padding()
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            if karten.isEmpty {
                mische()
            }
        }
        // Am Spielende stehen Auswertung und alle Karten untereinander, das braucht mehr Platz.
        .fensterMindestens(breite: 820, hoehe: fertig ? 900 : 640)
        // Auf dem iPhone ist ein Treffer oder Fehler auch zu spüren.
        .sensoryFeedback(.success, trigger: gefunden.count)
        .sensoryFeedback(.error, trigger: fehlversuche)
    }

    private func kartenAnsicht(_ karte: Karte) -> some View {
        let istGefunden = gefunden.contains(karte.vokabelID)
        let zeigtText = istGefunden || offen.contains(karte.id)
        // Zwei offene Karten sind immer ein falsches Paar, denn ein richtiges wird sofort abgeräumt.
        let istFalsch = offen.count == 2 && offen.contains(karte.id)
        let feiert = geradeGefunden == karte.vokabelID
        let farbe = istFalsch ? Color.red : feiert ? Color.green : (karte.istLatein ? rot : gruen)
        let betont = istFalsch || feiert

        return ZStack {
            if zeigtText {
                RoundedRectangle(cornerRadius: 12)
                    .fill(farbe.opacity(betont ? 0.3 : 0.15))
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(farbe, lineWidth: betont ? 3 : istGefunden ? 1 : 2)
                Text(karte.text)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .padding(6)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(rot.gradient)
                Image(systemName: "laurel.leading")
                    .font(.title)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(height: 92)
        .opacity(istGefunden && !feiert ? 0.45 : 1)
        .rotation3DEffect(.degrees(zeigtText ? 0 : 180), axis: (x: 0, y: 1, z: 0))
        .animation(.easeInOut(duration: 0.3), value: zeigtText)
        // Richtiges Paar: Die Karten hüpfen, leuchten grün und sprühen Funken.
        .scaleEffect(feiert ? 1.12 : 1)
        .shadow(color: feiert ? .green.opacity(0.8) : .clear, radius: feiert ? 14 : 0)
        .overlay {
            if feiert {
                Funken()
            }
        }
        .animation(.spring(duration: 0.45, bounce: 0.6), value: feiert)
        // Falsches Paar: Die Karten werden rot und schütteln sich.
        .modifier(Schuetteln(animatableData: Double(schuettelZahl[karte.id] ?? 0)))
        .zIndex(feiert ? 1 : 0)
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .onTapGesture {
            tippe(karte)
        }
        .accessibilityLabel(zeigtText ? karte.text : "Verdeckte Karte")
    }

    /// Legt bis zu acht neue Paare verdeckt aus.
    private func mische() {
        // Keine zwei Paare mit demselben Text, sonst gäbe es mehrere richtige Lösungen.
        var paare: [Vokabel] = []
        var benutzteTexte: Set<String> = []
        for vokabel in vokabeln.shuffled() where paare.count < 8 {
            if benutzteTexte.contains(vokabel.lateinKurz) || benutzteTexte.contains(vokabel.deutschKurz) {
                continue
            }
            benutzteTexte.insert(vokabel.lateinKurz)
            benutzteTexte.insert(vokabel.deutschKurz)
            paare.append(vokabel)
        }

        var neueKarten: [Karte] = []
        for (nummer, vokabel) in paare.enumerated() {
            neueKarten.append(Karte(id: nummer * 2, vokabelID: vokabel.id, text: vokabel.lateinKurz, istLatein: true))
            neueKarten.append(Karte(id: nummer * 2 + 1, vokabelID: vokabel.id, text: vokabel.deutschKurz, istLatein: false))
        }

        karten = neueKarten.shuffled()
        offen = []
        gefunden = []
        zuege = 0
        geradeGefunden = nil
        schuettelZahl = [:]
        meldung = nil
        start = Date()
    }

    private func tippe(_ karte: Karte) {
        if gefunden.contains(karte.vokabelID) || offen.contains(karte.id) {
            return
        }
        // Liegen noch zwei falsche Karten offen, werden sie jetzt wieder umgedreht.
        if offen.count == 2 {
            offen = []
        }
        offen.append(karte.id)

        if offen.count < 2 {
            return
        }
        zuege += 1
        let paar = karten.filter { offen.contains($0.id) }

        if paar[0].vokabelID == paar[1].vokabelID {
            gefunden.insert(karte.vokabelID)
            offen = []

            // Die beiden Karten feiern einen Moment lang.
            meldung = lobSprueche.randomElement()
            meldungIstLob = true
            let vokabel = karte.vokabelID
            geradeGefunden = vokabel
            Task {
                try? await Task.sleep(for: .seconds(0.9))
                if geradeGefunden == vokabel {
                    geradeGefunden = nil
                }
            }
            if fertig {
                dauer = Int(Date().timeIntervalSince(start))

                // Die Runde kommt in die Bestenliste.
                let ids = Set(karten.map { $0.vokabelID })
                let kapitel = Set(vokabeln.filter { ids.contains($0.id) }.map { $0.chapter })
                store.merke(Spielergebnis(spiel: Spiel.memory.rawValue, kapitel: kapitel.sorted(), richtung: "–",
                                          zuege: zuege, anzahl: anzahlPaare, dauer: dauer))
            }
        } else {
            // Kein Paar: Sobald die zweite Karte umgedreht ist, schütteln sich beide.
            meldung = tadelSprueche.randomElement()
            meldungIstLob = false
            fehlversuche += 1
            withAnimation(.linear(duration: 0.5).delay(0.3)) {
                for nummer in offen {
                    schuettelZahl[nummer, default: 0] += 1
                }
            }

            // Danach drehen sich die Karten nach kurzer Zeit von selbst wieder um.
            let zug = zuege
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                if zuege == zug && offen.count == 2 {
                    offen = []
                }
            }
        }
    }
}

/// Schüttelt eine Ansicht hin und her. Jede Erhöhung um 1 ergibt ein kurzes Schütteln.
struct Schuetteln: GeometryEffect {
    var animatableData: Double

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: sin(animatableData * .pi * 6) * 9, y: 0))
    }
}

/// Sterne und Funken, die einmal von der Mitte nach außen fliegen und dabei verblassen.
struct Funken: View {
    @State private var fliegt = false

    private let farben: [Color] = [.yellow, .orange, .green]

    var body: some View {
        ZStack {
            ForEach(0..<12, id: \.self) { nummer in
                let winkel = Double(nummer) / 12 * 2 * Double.pi
                Image(systemName: nummer % 2 == 0 ? "star.fill" : "sparkle")
                    .font(.system(size: nummer % 2 == 0 ? 16 : 12))
                    .foregroundStyle(farben[nummer % 3])
                    .scaleEffect(fliegt ? 0.4 : 1.3)
                    .offset(x: fliegt ? cos(winkel) * 85 : 0, y: fliegt ? sin(winkel) * 70 : 0)
                    .opacity(fliegt ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                fliegt = true
            }
        }
    }
}

#Preview {
    let store = VokabelStore()
    MemorySpiel(vokabeln: store.vokabeln(inKapitel: 2))
        .environment(store)
}
