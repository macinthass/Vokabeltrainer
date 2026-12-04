import SwiftUI

/// Die Übungsmodi: Karteikarten, Vokabeltest und die Spiele.
enum Modus: Hashable {
    case karteikarten
    case vokabeltest
    case spiel(Spiel)
}

/// Die Vokabelliste eines Kapitels mit Suche, Lernstatus und den beiden Übungsmodi.
/// Bei "Alle Kapitel" lässt sich zusätzlich auswählen, welche Kapitel dabei sein sollen.
struct KapitelView: View {
    @Environment(VokabelStore.self) private var store

    /// Ein Kapitel, alle Kapitel oder die Fehlerliste.
    let auswahl: Auswahl

    /// Der geöffnete Übungsmodus, nil solange die Liste zu sehen ist.
    @State private var modus: Modus?

    @State private var suchtext = ""
    @State private var nurUnsichere = false
    @State private var zufaelligeReihenfolge = true

    /// Die Kapitel, die bei "Alle Kapitel" abgewählt wurden. Am Anfang sind alle dabei.
    @State private var abgewaehlteKapitel: Set<Int> = []

    var body: some View {
        List {
            // Ganz oben nur die beiden Übungsmodi
            Section {
                HStack(spacing: 12) {
                    modusKachel(titel: "Karteikarten", symbol: "rectangle.on.rectangle.angled",
                                farbe: Color(red: 0.62, green: 0.17, blue: 0.13), ziel: .karteikarten)
                    modusKachel(titel: "Vokabeltest", symbol: "checklist",
                                farbe: Color(red: 0.70, green: 0.50, blue: 0.14), ziel: .vokabeltest)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section("Spiele") {
                HStack(spacing: 12) {
                    ForEach(Spiel.allCases, id: \.self) { spiel in
                        modusKachel(titel: spiel.rawValue, symbol: spiel.symbol,
                                    farbe: spiel.farbe, ziel: .spiel(spiel), klein: true)
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            if auswahl == .alleKapitel {
                Section("Kapitel") {
                    // Alle Schalter stehen zusammen in einer Zeile der Liste.
                    // So kommen die Kapitelnummern 1–6 den Vokabeln mit den Nummern 1–6
                    // weiter unten in derselben Liste nicht in die Quere.
                    VStack(spacing: 10) {
                        Toggle("Alle Kapitel", isOn: alleKapitelGewaehlt)
                        ForEach(store.kapitel, id: \.self) { nummer in
                            Toggle("Kapitel \(nummer)", isOn: istGewaehlt(nummer))
                        }
                    }
                }
            }

            Section("Optionen") {
                Toggle("Nur unsichere Vokabeln", isOn: $nurUnsichere)
                Toggle("Zufällige Reihenfolge", isOn: $zufaelligeReihenfolge)
            }

            Section("Vokabeln") {
                ForEach(gefundeneVokabeln) { vokabel in
                    vokabelZeile(vokabel)
                }
                if auswahl == .fehlerliste && vokabelnDerAuswahl.isEmpty {
                    Text("Hier landen die Vokabeln, die du im Vokabeltest falsch beantwortest.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .toggleStyle(.switch)
        .navigationTitle(titel)
        .searchable(text: $suchtext, prompt: "Vokabel suchen")
        .navigationDestination(item: $modus) { modus in
            switch modus {
            case .karteikarten:
                KarteikartenView(vokabeln: uebungsVokabeln, zufaellig: zufaelligeReihenfolge)
            case .vokabeltest:
                VokabeltestView(vokabeln: testVokabeln, vorauswahl: testKapitel, zufaellig: zufaelligeReihenfolge)
            case .spiel(let spiel):
                // Kapitel und "nur unsichere" lassen sich im Spiel selbst noch einmal ändern.
                SpielView(spiel: spiel,
                          vokabeln: auswahl == .fehlerliste ? store.fehlerVokabeln : store.vokabeln,
                          vorauswahl: testKapitel, nurUnsichereVorgabe: nurUnsichere)
            }
        }
    }

    /// Eine farbige Kachel, die einen Übungsmodus öffnet. Die Spiele bekommen kleinere Kacheln.
    private func modusKachel(titel: String, symbol: String, farbe: Color, ziel: Modus, klein: Bool = false) -> some View {
        Button {
            modus = ziel
        } label: {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: klein ? 24 : 34))
                    .frame(height: klein ? 28 : 40)
                Text(titel)
                    .font(klein ? .subheadline.bold() : .headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !klein {
                    Text("\(uebungsVokabeln.count) Vokabeln")
                        .font(.caption)
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, klein ? 14 : 20)
            .padding(.horizontal, 4)
            .background(farbe.gradient, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(uebungsVokabeln.isEmpty)
        .opacity(uebungsVokabeln.isEmpty ? 0.4 : 1)
    }

    private var titel: String {
        if case .kapitel(let nummer) = auswahl {
            return "Kapitel \(nummer)"
        }
        if auswahl == .fehlerliste {
            return "Fehlerliste"
        }
        if abgewaehlteKapitel.isEmpty {
            return "Alle Kapitel"
        }
        let gewaehlte = store.kapitel.filter { !abgewaehlteKapitel.contains($0) }
        if gewaehlte.isEmpty {
            return "Kein Kapitel gewählt"
        }
        return "Kapitel " + gewaehlte.map { String($0) }.joined(separator: ", ")
    }

    /// Der Schalter "Alle Kapitel": an, wenn kein Kapitel abgewählt ist.
    private var alleKapitelGewaehlt: Binding<Bool> {
        Binding(
            get: { abgewaehlteKapitel.isEmpty },
            set: { alle in
                abgewaehlteKapitel = alle ? [] : Set(store.kapitel)
            }
        )
    }

    /// Verbindet einen Kapitel-Schalter mit der Menge der abgewählten Kapitel.
    private func istGewaehlt(_ nummer: Int) -> Binding<Bool> {
        Binding(
            get: { !abgewaehlteKapitel.contains(nummer) },
            set: { gewaehlt in
                if gewaehlt {
                    abgewaehlteKapitel.remove(nummer)
                } else {
                    abgewaehlteKapitel.insert(nummer)
                }
            }
        )
    }

    /// Alle Vokabeln dieser Ansicht: ein Kapitel, die ausgewählten Kapitel oder die Fehlerliste.
    private var vokabelnDerAuswahl: [Vokabel] {
        switch auswahl {
        case .kapitel(let nummer):
            return store.vokabeln(inKapitel: nummer)
        case .fehlerliste:
            return store.fehlerVokabeln
        case .alleKapitel:
            return store.vokabeln.filter { !abgewaehlteKapitel.contains($0.chapter) }
        case .bestenliste, .grammatik:
            return []
        }
    }

    /// Die Vokabeln für Karteikarten und Vokabeltest.
    private var uebungsVokabeln: [Vokabel] {
        if nurUnsichere {
            return vokabelnDerAuswahl.filter { !store.istGelernt($0) }
        }
        return vokabelnDerAuswahl
    }

    /// Alle Vokabeln, aus denen ein Vokabeltest bestehen kann.
    /// Die Kapitel lassen sich im Test selbst noch einmal ändern.
    private var testVokabeln: [Vokabel] {
        let alle = auswahl == .fehlerliste ? store.fehlerVokabeln : store.vokabeln
        if nurUnsichere {
            return alle.filter { !store.istGelernt($0) }
        }
        return alle
    }

    /// Die Kapitel, die im Vokabeltest schon ausgewählt sein sollen.
    private var testKapitel: Set<Int> {
        switch auswahl {
        case .kapitel(let nummer):
            return [nummer]
        case .fehlerliste:
            return Set(store.kapitel)
        case .alleKapitel:
            return Set(store.kapitel).subtracting(abgewaehlteKapitel)
        case .bestenliste, .grammatik:
            return []
        }
    }

    /// Die Vokabeln, die zur Suche passen. Makrons und Großschreibung sind egal.
    private var gefundeneVokabeln: [Vokabel] {
        let gesucht = suchtext.vereinfacht
        if gesucht.isEmpty {
            return vokabelnDerAuswahl
        }
        return vokabelnDerAuswahl.filter { vokabel in
            vokabel.latin.vereinfacht.contains(gesucht)
                || vokabel.forms.vereinfacht.contains(gesucht)
                || vokabel.german.vereinfacht.contains(gesucht)
        }
    }

    private func vokabelZeile(_ vokabel: Vokabel) -> some View {
        let gelernt = store.istGelernt(vokabel)

        return HStack {
            VStack(alignment: .leading) {
                Text(vokabel.latin)
                    .font(.headline)
                if !vokabel.forms.isEmpty {
                    Text(vokabel.forms)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(vokabel.german)
            }

            Spacer()

            // Tippen auf das Häkchen wechselt zwischen "gelernt" und "unsicher".
            Button {
                store.setze(vokabel, gelernt: !gelernt)
            } label: {
                Image(systemName: gelernt ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(gelernt ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(gelernt ? "Gelernt" : "Unsicher")
        }
    }
}

#Preview {
    NavigationStack {
        KapitelView(auswahl: .alleKapitel)
    }
    .environment(VokabelStore())
}
