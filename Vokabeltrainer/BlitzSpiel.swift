import SwiftUI
import Combine

/// Blitzrunde: 60 Sekunden lang zu jeder Vokabel die richtige von vier Antworten antippen.
struct BlitzSpiel: View {
    @Environment(VokabelStore.self) private var store

    let vokabeln: [Vokabel]
    let richtung: Richtung

    struct Antwort: Identifiable {
        let id: Int
        let text: String
        let istRichtig: Bool
    }

    /// Der Rekord bleibt auch nach dem Beenden der App gespeichert.
    @AppStorage("blitzRekord") private var rekord = 0

    /// Die Vokabeln, die in diesem Durchgang noch nicht dran waren.
    @State private var stapel: [Vokabel] = []
    @State private var frage: Vokabel?
    @State private var frageRichtung = Richtung.lateinDeutsch
    @State private var antworten: [Antwort] = []
    /// Die angetippte Antwort, nil solange noch nichts gewählt ist.
    @State private var gewaehlt: Int?

    @State private var punkte = 0
    @State private var fehler = 0
    @State private var ende = Date()
    @State private var restzeit = 60.0
    @State private var vorbei = false
    @State private var neuerRekord = false

    private let spieldauer = 60.0
    private let farbe = Spiel.blitz.farbe
    private let takt = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 20) {
            if vorbei {
                SpielEnde(spruch: Spruch(latein: "Tempus fūgit!", deutsch: "Die Zeit ist verflogen!"),
                          ergebnis: "\(punkte) richtige Antworten · \(fehler) Fehler",
                          zusatz: neuerRekord ? "Neuer Rekord!" : "Rekord: \(rekord)",
                          farbe: farbe) {
                    starte()
                }
            } else if let frage {
                ProgressView(value: restzeit, total: spieldauer)
                    .tint(restzeit < 10 ? .red : farbe)

                HStack {
                    Label("\(Int(restzeit.rounded(.up))) s", systemImage: "timer")
                    Spacer()
                    Text("\(punkte) Punkte · Rekord \(rekord)")
                }
                .foregroundStyle(.secondary)
                .monospacedDigit()

                Text(frageRichtung.rawValue)
                    .foregroundStyle(.secondary)
                Text(frageRichtung == .lateinDeutsch ? frage.latin : frage.german)
                    .font(.title)
                    .frame(minHeight: 80)

                ForEach(Array(antworten.enumerated()), id: \.element.id) { nummer, antwort in
                    Button {
                        waehle(antwort)
                    } label: {
                        Text(antwort.text)
                            .font(.title3)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.bordered)
                    .tint(antwortFarbe(antwort))
                    // Auf dem Mac geht es auch mit den Tasten 1 bis 4.
                    .keyboardShortcut(KeyEquivalent(Character("\(nummer + 1)")), modifiers: [])
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: 500, maxHeight: .infinity, alignment: .top)
        .onAppear {
            if frage == nil {
                starte()
            }
        }
        .fensterMindestens(breite: 720, hoehe: 620)
        .onReceive(takt) { _ in
            if vorbei || frage == nil {
                return
            }
            restzeit = max(0, ende.timeIntervalSinceNow)
            if restzeit == 0 {
                beende()
            }
        }
    }

    /// Nach dem Antippen wird die richtige Antwort grün und eine falsch gewählte rot.
    private func antwortFarbe(_ antwort: Antwort) -> Color? {
        if gewaehlt == nil {
            return nil
        }
        if antwort.istRichtig {
            return .green
        }
        return antwort.id == gewaehlt ? .red : nil
    }

    private func starte() {
        punkte = 0
        fehler = 0
        vorbei = false
        neuerRekord = false
        stapel = []
        restzeit = spieldauer
        ende = Date().addingTimeInterval(spieldauer)
        naechsteFrage()
    }

    private func beende() {
        vorbei = true

        // Die Runde kommt in die Bestenliste.
        store.merke(Spielergebnis(spiel: Spiel.blitz.rawValue,
                                  kapitel: Set(vokabeln.map { $0.chapter }).sorted(),
                                  richtung: richtung.rawValue,
                                  punkte: punkte, fehler: fehler, dauer: Int(spieldauer)))
        if punkte > rekord {
            rekord = punkte
            neuerRekord = true
        }
    }

    private func naechsteFrage() {
        // Erst wenn alle Vokabeln einmal dran waren, geht es von vorn los.
        if stapel.isEmpty {
            stapel = vokabeln.shuffled()
        }
        let vokabel = stapel.removeLast()

        var neueRichtung = richtung
        if richtung == .gemischt {
            neueRichtung = Bool.random() ? .lateinDeutsch : .deutschLatein
        }

        // Drei falsche Antworten aus allen Vokabeln der App, am liebsten von derselben Art
        // (Verb oder kein Verb), damit die richtige nicht sofort auffällt.
        let richtigerText = antwortText(vokabel, neueRichtung)
        var neueAntworten = [Antwort(id: vokabel.id, text: richtigerText, istRichtig: true)]
        var benutzteTexte: Set<String> = [richtigerText]
        let andere = store.vokabeln.filter { $0.isVerb == vokabel.isVerb }.shuffled()
            + store.vokabeln.filter { $0.isVerb != vokabel.isVerb }.shuffled()

        for kandidat in andere where neueAntworten.count < 4 {
            let text = antwortText(kandidat, neueRichtung)
            if !benutzteTexte.contains(text) {
                benutzteTexte.insert(text)
                neueAntworten.append(Antwort(id: kandidat.id, text: text, istRichtig: false))
            }
        }

        frage = vokabel
        frageRichtung = neueRichtung
        antworten = neueAntworten.shuffled()
        gewaehlt = nil
    }

    private func antwortText(_ vokabel: Vokabel, _ richtung: Richtung) -> String {
        richtung == .lateinDeutsch ? vokabel.deutschKurz : vokabel.lateinKurz
    }

    private func waehle(_ antwort: Antwort) {
        if gewaehlt != nil || vorbei {
            return
        }
        gewaehlt = antwort.id
        if antwort.istRichtig {
            punkte += 1
        } else {
            fehler += 1
        }

        // Nach einem Fehler bleibt die Lösung etwas länger stehen. Das kostet Zeit.
        let pause = antwort.istRichtig ? 0.35 : 1.5
        Task {
            try? await Task.sleep(for: .seconds(pause))
            if !vorbei {
                naechsteFrage()
            }
        }
    }
}

#Preview {
    let store = VokabelStore()
    BlitzSpiel(vokabeln: store.vokabeln(inKapitel: 2), richtung: .gemischt)
        .environment(store)
}
