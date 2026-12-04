import SwiftUI

/// Karteikarten: Vorderseite Latein, Rückseite Deutsch.
/// Bei Verben sind die Stammformen zuerst verdeckt und werden einzeln aufgedeckt.
struct KarteikartenView: View {
    @Environment(VokabelStore.self) private var store

    let vokabeln: [Vokabel]
    let zufaellig: Bool

    @State private var karten: [Vokabel] = []
    @State private var index = 0
    @State private var umgedreht = false
    @State private var anzahlSichtbareFormen = 0

    private let formenNamen = stammformenNamen

    var body: some View {
        VStack(spacing: 20) {
            if index < karten.count {
                let karte = karten[index]

                HStack {
                    Text("Karte \(index + 1) von \(karten.count)")
                    Spacer()
                    Text(store.istGelernt(karte) ? "gelernt" : "unsicher")
                }
                .foregroundStyle(.secondary)

                kartenAnsicht(karte)

                HStack {
                    Button("Zurück", systemImage: "chevron.left") {
                        zeigeKarte(index - 1)
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(index == 0)

                    Button("Umdrehen") {
                        umgedreht.toggle()
                    }
                    .keyboardShortcut(.space, modifiers: [])

                    Button("Weiter", systemImage: "chevron.right") {
                        zeigeKarte(index + 1)
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    .disabled(index == karten.count - 1)
                }

                HStack {
                    Button("Unsicher") {
                        store.setze(karte, gelernt: false)
                        zeigeKarte(index + 1)
                    }
                    Button("Gelernt") {
                        store.setze(karte, gelernt: true)
                        zeigeKarte(index + 1)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .buttonStyle(.bordered)
        .padding()
        .frame(maxWidth: 500)
        .navigationTitle("Karteikarten")
        .onAppear {
            // Die Karten einmal festlegen, wenn die Ansicht geöffnet wird.
            if karten.isEmpty {
                karten = zufaellig ? vokabeln.shuffled() : vokabeln
            }
        }
    }

    private func kartenAnsicht(_ karte: Vokabel) -> some View {
        VStack(spacing: 16) {
            if umgedreht {
                Text(karte.german)
                    .font(.title)
                if !karte.note.isEmpty {
                    Text(karte.note)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(karte.latin)
                    .font(.largeTitle)

                if karte.isVerb {
                    stammformenAnsicht(karte.stammformen)
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .onTapGesture {
            umgedreht.toggle()
        }
    }

    /// Zeigt die schon aufgedeckten Stammformen und einen Knopf für die nächste.
    private func stammformenAnsicht(_ formen: [String]) -> some View {
        VStack(spacing: 8) {
            ForEach(0..<anzahlSichtbareFormen, id: \.self) { nummer in
                if nummer < formen.count {
                    Text("\(name(vonForm: nummer)): \(formen[nummer])")
                        .font(.title3)
                }
            }

            if anzahlSichtbareFormen < formen.count {
                Button("\(name(vonForm: anzahlSichtbareFormen)) anzeigen") {
                    anzahlSichtbareFormen += 1
                }
            }
        }
    }

    private func name(vonForm nummer: Int) -> String {
        nummer < formenNamen.count ? formenNamen[nummer] : "Form \(nummer + 1)"
    }

    /// Wechselt zu einer anderen Karte und zeigt wieder die Vorderseite.
    private func zeigeKarte(_ neuerIndex: Int) {
        if neuerIndex < 0 || neuerIndex >= karten.count {
            return
        }
        index = neuerIndex
        umgedreht = false
        anzahlSichtbareFormen = 0
    }
}

#Preview {
    let store = VokabelStore()
    NavigationStack {
        KarteikartenView(vokabeln: store.vokabeln(inKapitel: 1), zufaellig: true)
    }
    .environment(store)
}
