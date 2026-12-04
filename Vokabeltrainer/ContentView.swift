import SwiftUI
import UniformTypeIdentifiers

/// Was in der Seitenleiste ausgewählt werden kann.
enum Auswahl: Hashable {
    case alleKapitel
    case kapitel(Int)
    case fehlerliste
    case bestenliste
    case grammatik(Grammatikbereich)
}

/// Startansicht: links die Kapitelauswahl, rechts das gewählte Kapitel.
/// Auf dem iPhone wird daraus automatisch eine Liste mit Zurück-Navigation.
struct ContentView: View {
    @Environment(VokabelStore.self) private var store

    /// Beim Start ist "Alle Kapitel" ausgewählt. nil bedeutet "nichts gewählt".
    @State private var auswahl: Auswahl? = .alleKapitel

    /// Der Startbildschirm ist nur in den ersten Sekunden zu sehen.
    @State private var zeigtSplash = true

    /// Für den Import eines Lernstands von einem anderen Gerät.
    @State private var zeigtImport = false
    @State private var importMeldung: String?

    var body: some View {
        NavigationSplitView {
            List(selection: $auswahl) {
                kapitelZeile(titel: "Alle Kapitel", kapitel: 0)
                    .tag(Auswahl.alleKapitel)

                Section("Kapitel") {
                    ForEach(store.kapitel, id: \.self) { nummer in
                        kapitelZeile(titel: "Kapitel \(nummer)", kapitel: nummer)
                            .tag(Auswahl.kapitel(nummer))
                    }
                }

                Section("Wiederholen") {
                    LabeledContent("Fehlerliste", value: "\(store.fehlerIDs.count)")
                        .tag(Auswahl.fehlerliste)
                }

                Section("Grammatik") {
                    ForEach(Grammatikbereich.allCases, id: \.self) { bereich in
                        Text(bereich.rawValue)
                            .tag(Auswahl.grammatik(bereich))
                    }
                }

                Section("Auswertung") {
                    LabeledContent("Bestenliste", value: "\(store.testergebnisse.count + store.spielergebnisse.count)")
                        .tag(Auswahl.bestenliste)
                }

                Section("Lernstand abgleichen") {
                    ShareLink(item: store.lernstandDatei,
                              preview: SharePreview("Lernstand Ars Latina II",
                                                    image: Image(systemName: "arrow.triangle.2.circlepath"))) {
                        Label("Lernstand exportieren", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        zeigtImport = true
                    } label: {
                        Label("Lernstand importieren", systemImage: "square.and.arrow.down")
                    }
                }
            }
            .navigationTitle("Ars Latina II")
        } detail: {
            NavigationStack {
                if auswahl == .bestenliste {
                    BestenlisteView()
                } else if case .grammatik(let bereich) = auswahl {
                    GrammatikView(bereich: bereich)
                        .id(bereich)
                } else if let auswahl {
                    KapitelView(auswahl: auswahl)
                        .id(auswahl) // setzt Suche und Schalter beim Wechsel zurück
                } else {
                    ContentUnavailableView("Kapitel wählen", systemImage: "book")
                }
            }
        }
        .fileImporter(isPresented: $zeigtImport, allowedContentTypes: [.json]) { ergebnis in
            behandleImport(ergebnis)
        }
        .alert("Lernstand", isPresented: Binding(
            get: { importMeldung != nil },
            set: { if !$0 { importMeldung = nil } }
        )) {
            Button("OK") {}
        } message: {
            Text(importMeldung ?? "")
        }
        .overlay {
            if zeigtSplash {
                SplashView()
                    .transition(.opacity)
                    .onTapGesture {
                        blendeSplashAus() // Tippen überspringt den Startbildschirm
                    }
            }
        }
        .task {
            // Nach zweieinhalb Sekunden verschwindet der Startbildschirm von selbst.
            try? await Task.sleep(for: .seconds(2.5))
            blendeSplashAus()
        }
    }

    /// Liest die gewählte Lernstand-Datei ein und führt sie mit dem eigenen Stand zusammen.
    private func behandleImport(_ ergebnis: Result<URL, Error>) {
        switch ergebnis {
        case .failure(let fehler):
            importMeldung = "Die Datei konnte nicht geöffnet werden: \(fehler.localizedDescription)"
        case .success(let url):
            let zugriff = url.startAccessingSecurityScopedResource()
            defer {
                if zugriff { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let daten = try Data(contentsOf: url)
                let neu = try store.importiereLernstand(aus: daten)
                if neu == 0 {
                    importMeldung = "Beide Geräte waren bereits auf demselben Stand."
                } else {
                    importMeldung = "\(neu) Vokabeln wurden zusätzlich als gelernt übernommen."
                }
            } catch {
                importMeldung = "Das ist keine gültige Lernstand-Datei."
            }
        }
    }

    private func blendeSplashAus() {
        withAnimation(.easeOut(duration: 0.6)) {
            zeigtSplash = false
        }
    }

    /// Eine Zeile der Kapitelliste mit Fortschritt, z. B. "Kapitel 1    8 / 13".
    /// Kapitel 0 bedeutet "alle Kapitel".
    private func kapitelZeile(titel: String, kapitel: Int) -> some View {
        let gelernt = store.anzahlGelernt(inKapitel: kapitel)
        let gesamt = store.vokabeln(inKapitel: kapitel).count

        return LabeledContent(titel, value: "\(gelernt) / \(gesamt)")
    }
}

#Preview {
    ContentView()
        .environment(VokabelStore())
}
