import SwiftUI

/// Die Vokabelspiele.
enum Spiel: String, CaseIterable, Hashable {
    case memory = "Memory"
    case blitz = "Blitzrunde"
    case galgen = "Galgenmännchen"

    var symbol: String {
        switch self {
        case .memory: return "square.grid.2x2.fill"
        case .blitz: return "bolt.fill"
        case .galgen: return "keyboard"
        }
    }

    var farbe: Color {
        switch self {
        case .memory: return Color(red: 0.30, green: 0.45, blue: 0.20)
        case .blitz: return Color(red: 0.16, green: 0.36, blue: 0.55)
        case .galgen: return Color(red: 0.42, green: 0.25, blue: 0.50)
        }
    }

    var beschreibung: String {
        switch self {
        case .memory:
            return "Decke immer zwei Karten auf und finde die Paare aus lateinischem Wort und deutscher Bedeutung."
        case .blitz:
            return "60 Sekunden, vier Antworten zur Auswahl: Wie viele Vokabeln schaffst du?"
        case .galgen:
            return "Tippe die Lösung Buchstabe für Buchstabe ein. Jeder falsche Buchstabe zeichnet ein Teil am Galgenmännchen, jedes fehlerfrei gelöste Wort nimmt eines wieder weg. Beim letzten Teil, dem Mund, ist das Spiel aus."
        }
    }

    /// Beim Memory liegen immer beide Sprachen auf dem Tisch, eine Richtung gibt es dort nicht.
    var hatRichtung: Bool {
        self != .memory
    }
}

/// Ein Spiel: erst die Einstellungen (Kapitel, nur unsichere, Richtung), dann das Spiel selbst.
struct SpielView: View {
    @Environment(VokabelStore.self) private var store

    let spiel: Spiel
    /// Alle Vokabeln, aus denen das Spiel zusammengestellt werden kann.
    let vokabeln: [Vokabel]
    /// Die Kapitel, die beim Öffnen schon ausgewählt sind.
    let vorauswahl: Set<Int>
    /// Ob "Nur unsichere Vokabeln" beim Öffnen schon eingeschaltet ist.
    let nurUnsichereVorgabe: Bool

    @State private var laeuft = false
    @State private var vorbereitet = false

    // Einstellungen
    @State private var gewaehlteKapitel: Set<Int> = []
    @State private var nurUnsichere = false
    @State private var richtung = Richtung.gemischt

    var body: some View {
        Group {
            if laeuft {
                switch spiel {
                case .memory:
                    MemorySpiel(vokabeln: spielVokabeln)
                case .blitz:
                    BlitzSpiel(vokabeln: spielVokabeln, richtung: richtung)
                case .galgen:
                    GalgenSpiel(vokabeln: spielVokabeln, richtung: richtung)
                }
            } else {
                einstellungenAnsicht
            }
        }
        .navigationTitle(spiel.rawValue)
        .toolbar {
            if laeuft {
                ToolbarItem {
                    Button("Einstellungen") {
                        laeuft = false
                    }
                }
            }
        }
        .onAppear {
            if !vorbereitet {
                gewaehlteKapitel = vorauswahl
                nurUnsichere = nurUnsichereVorgabe
                vorbereitet = true
            }
        }
    }

    private var einstellungenAnsicht: some View {
        Form {
            Section {
                Label(spiel.beschreibung, systemImage: spiel.symbol)
            }

            Section("Kapitel") {
                KapitelSchalter(kapitel: vorhandeneKapitel, gewaehlt: $gewaehlteKapitel)
            }

            Section("Optionen") {
                Toggle("Nur unsichere Vokabeln", isOn: $nurUnsichere)
                if spiel.hatRichtung {
                    Picker("Richtung", selection: $richtung) {
                        ForEach(Richtung.allCases, id: \.self) { richtung in
                            Text(richtung.rawValue)
                        }
                    }
                }
            }

            Section {
                Button("Spiel starten") {
                    laeuft = true
                }
                .buttonStyle(.borderedProminent)
                .disabled(spielVokabeln.isEmpty)
            } footer: {
                Text(spielVokabeln.isEmpty ? "Mit dieser Auswahl gibt es keine Vokabeln."
                                           : "\(spielVokabeln.count) Vokabeln stehen zur Auswahl.")
            }
        }
        .formStyle(.grouped)
        .pickerStyle(.menu)
    }

    /// Die Kapitel, aus denen überhaupt Vokabeln vorhanden sind.
    private var vorhandeneKapitel: [Int] {
        Set(vokabeln.map { $0.chapter }).sorted()
    }

    /// Die Vokabeln, die nach den Einstellungen im Spiel vorkommen können.
    private var spielVokabeln: [Vokabel] {
        vokabeln.filter { vokabel in
            gewaehlteKapitel.contains(vokabel.chapter) && (!nurUnsichere || !store.istGelernt(vokabel))
        }
    }
}

/// Der Abschluss eines Spiels: lateinischer Spruch, Ergebnis und "Noch einmal".
struct SpielEnde: View {
    let spruch: Spruch
    let ergebnis: String
    var zusatz: String?
    let farbe: Color
    let nochmal: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "laurel.leading")
                .font(.system(size: 40))
                .foregroundStyle(farbe)
            Text(spruch.latein)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(farbe)
            Text(spruch.deutsch)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(ergebnis)
                .font(.title3)
            if let zusatz {
                Text(zusatz)
                    .foregroundStyle(.secondary)
            }
            Button("Noch einmal", systemImage: "arrow.counterclockwise") {
                nochmal()
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(farbe.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    let store = VokabelStore()
    NavigationStack {
        SpielView(spiel: .blitz, vokabeln: store.vokabeln, vorauswahl: [1, 2], nurUnsichereVorgabe: false)
    }
    .environment(store)
}
