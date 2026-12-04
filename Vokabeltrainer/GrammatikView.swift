import SwiftUI

/// Die Übersicht eines Grammatikbereichs: alle Themen zum Lernen und eine gemischte Abfrage.
struct GrammatikView: View {
    let bereich: Grammatikbereich

    var body: some View {
        List {
            Section {
                NavigationLink {
                    FormenAbfrageView(titel: bereich.rawValue, fragen: alleFragen)
                } label: {
                    Label("Gemischte Abfrage", systemImage: "checklist")
                }
            } footer: {
                Text("Zehn zufällige Formen aus allen Tabellen dieses Bereichs.")
            }

            Section("Lernen und üben") {
                ForEach(bereich.themen) { thema in
                    NavigationLink {
                        ThemaView(thema: thema)
                    } label: {
                        VStack(alignment: .leading) {
                            Text(thema.titel)
                                .font(.headline)
                            Text(thema.beispiel)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(bereich.rawValue)
    }

    private var alleFragen: [Formfrage] {
        bereich.themen.flatMap { $0.fragen(aus: $0.tafeln) }
    }
}

/// Ein Thema: die Tabellen zum Lernen oder zum Ausfüllen, dazu die Abfrage einzelner Formen.
struct ThemaView: View {
    let thema: Thema

    enum Ansicht: String, CaseIterable {
        case lernen = "Lernen"
        case ausfuellen = "Ausfüllen"
    }

    @State private var ansicht = Ansicht.lernen
    /// Bei Verben: die gewählte Tabelle (Zeit, Imperativ oder Infinitive). -1 bedeutet "alle".
    @State private var gewaehlteTafel = 0
    /// Die getippten Formen beim Ausfüllen. Der Schlüssel ist Tabelle, Zeile und Spalte.
    @State private var eingaben: [String: String] = [:]
    @State private var geprueft = false

    /// Verben haben so viele Tabellen, dass immer nur eine auf einmal gezeigt wird.
    private var hatAuswahl: Bool {
        thema.tafeln.count > 3
    }

    private var sichtbareTafeln: [Tafel] {
        if hatAuswahl && gewaehlteTafel >= 0 {
            return [thema.tafeln[gewaehlteTafel]]
        }
        return thema.tafeln
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(thema.beispiel)
                    .font(.title3)

                Picker("Ansicht", selection: $ansicht) {
                    ForEach(Ansicht.allCases, id: \.self) { ansicht in
                        Text(ansicht.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 300)

                if hatAuswahl {
                    Picker("Tabelle", selection: $gewaehlteTafel) {
                        ForEach(thema.tafeln.indices, id: \.self) { nummer in
                            Text(thema.tafeln[nummer].titel).tag(nummer)
                        }
                        Text("Alle Tabellen").tag(-1)
                    }
                    .pickerStyle(.menu)
                    .fixedSize()
                }

                ForEach(sichtbareTafeln) { tafel in
                    tafelAnsicht(tafel)
                }

                if ansicht == .ausfuellen {
                    HStack {
                        Button("Prüfen") {
                            geprueft = true
                        }
                        .buttonStyle(.borderedProminent)
                        Button("Leeren") {
                            eingaben = [:]
                            geprueft = false
                        }
                        .buttonStyle(.bordered)

                        if geprueft {
                            Text("\(anzahlRichtig) von \(anzahlFelder) richtig")
                                .font(.headline)
                                .foregroundStyle(anzahlRichtig == anzahlFelder ? .green : .primary)
                        }
                    }
                }

                NavigationLink {
                    FormenAbfrageView(titel: thema.titel, fragen: thema.fragen(aus: sichtbareTafeln))
                } label: {
                    Label("Formen einzeln abfragen", systemImage: "checklist")
                }
                .buttonStyle(.bordered)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(thema.titel)
        .onChange(of: gewaehlteTafel) {
            geprueft = false
        }
        // Bei Verben stehen vier Reihen nebeneinander.
        .fensterMindestens(breite: thema.tafeln.count > 3 ? 1100 : 900, hoehe: 700)
    }

    // MARK: - Tabelle

    private func tafelAnsicht(_ tafel: Tafel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if thema.tafeln.count > 1 {
                Text(tafel.titel)
                    .font(.headline)
            }
            // Breite Tabellen lassen sich auf dem iPhone zur Seite schieben.
            ScrollView(.horizontal) {
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 10) {
                    GridRow {
                        Text("")
                        ForEach(tafel.spalten, id: \.self) { spalte in
                            Text(spalte)
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                        }
                    }
                    ForEach(tafel.zeilen.indices, id: \.self) { zeile in
                        GridRow {
                            Text(tafel.zeilen[zeile])
                                .foregroundStyle(.secondary)
                            ForEach(tafel.spalten.indices, id: \.self) { spalte in
                                zelle(tafel, zeile, spalte)
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }

    private func schluessel(_ tafel: Tafel, _ zeile: Int, _ spalte: Int) -> String {
        "\(tafel.id)|\(zeile)|\(spalte)"
    }

    /// Ein Feld der Tabelle: beim Lernen die Form, beim Ausfüllen ein Eingabefeld.
    @ViewBuilder
    private func zelle(_ tafel: Tafel, _ zeile: Int, _ spalte: Int) -> some View {
        let form = tafel.formen[zeile][spalte]

        if ansicht == .lernen || form == "—" {
            Text(form)
                .font(.title3)
                .textSelection(.enabled)
        } else {
            let name = schluessel(tafel, zeile, spalte)
            let richtig = formIstRichtig(eingaben[name] ?? "", loesung: form)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    TextField("", text: Binding(
                        get: { eingaben[name] ?? "" },
                        set: { eingaben[name] = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .frame(width: 150)

                    if geprueft {
                        Image(systemName: richtig ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(richtig ? .green : .red)
                    }
                }
                // Nach dem Prüfen steht unter einem falschen Feld die richtige Form.
                if geprueft && !richtig {
                    Text(form)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    /// Alle ausfüllbaren Felder der sichtbaren Tabellen, jeweils mit ihrer Lösung.
    private var felder: [(name: String, loesung: String)] {
        var ergebnis: [(name: String, loesung: String)] = []
        for tafel in sichtbareTafeln {
            for zeile in tafel.zeilen.indices {
                for spalte in tafel.spalten.indices where tafel.formen[zeile][spalte] != "—" {
                    ergebnis.append((schluessel(tafel, zeile, spalte), tafel.formen[zeile][spalte]))
                }
            }
        }
        return ergebnis
    }

    private var anzahlFelder: Int {
        felder.count
    }

    private var anzahlRichtig: Int {
        felder.filter { formIstRichtig(eingaben[$0.name] ?? "", loesung: $0.loesung) }.count
    }
}

/// Fragt zehn zufällige Formen einzeln ab und gibt am Ende eine Note.
struct FormenAbfrageView: View {
    let titel: String
    /// Alle Formen, aus denen die Abfrage zusammengestellt wird.
    let fragen: [Formfrage]

    @State private var runde: [Formfrage] = []
    @State private var index = 0
    @State private var eingabe = ""
    @State private var geprueft = false
    @State private var warRichtig = false
    @State private var spruch = lobSprueche[0]
    @State private var punkte = 0
    @State private var falsche: [Formfrage] = []
    @State private var vorbei = false

    @FocusState private var eingabeHatFokus: Bool

    var body: some View {
        Group {
            if vorbei {
                ergebnisAnsicht
            } else if index < runde.count {
                frageAnsicht(runde[index])
                    .padding()
                    .frame(maxWidth: 500, maxHeight: .infinity, alignment: .top)
            }
        }
        .navigationTitle("Abfrage: \(titel)")
        .onAppear {
            if runde.isEmpty {
                starte()
            }
        }
        .fensterMindestens(breite: 760, hoehe: vorbei ? 800 : 600)
    }

    private func frageAnsicht(_ frage: Formfrage) -> some View {
        VStack(spacing: 20) {
            ProgressView(value: Double(index), total: Double(runde.count))

            Text("Frage \(index + 1) von \(runde.count) · \(punkte) Punkte")
                .foregroundStyle(.secondary)

            Text(frage.lemma)
                .font(.title)
            Text(frage.beschreibung)
                .font(.title3)

            // Das Eingabefeld gibt es nur, solange noch eine Antwort erwartet wird.
            if !geprueft {
                TextField("Form", text: $eingabe)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .focused($eingabeHatFokus)
                    .onSubmit {
                        pruefe(frage)
                    }

                Button("Prüfen") {
                    pruefe(frage)
                }
                .buttonStyle(.borderedProminent)
            } else {
                VStack(spacing: 8) {
                    Label(spruch.latein, systemImage: warRichtig ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title2.bold())
                        .foregroundStyle(warRichtig ? .green : .red)
                    Text(spruch.deutsch)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()

                    Text(frage.loesung)
                        .font(.title3.bold())
                    if !warRichtig {
                        Text("Deine Antwort: \(eingabe.isEmpty ? "–" : eingabe)")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))

                // Ohne Eingabefeld führt die Eingabetaste über diesen Knopf weiter.
                Button(index + 1 < runde.count ? "Nächste Form" : "Zur Auswertung") {
                    weiter()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .multilineTextAlignment(.center)
    }

    private var ergebnisAnsicht: some View {
        let prozent = runde.isEmpty ? 0 : Int((Double(punkte) / Double(runde.count) * 100).rounded())

        return List {
            Section {
                UrkundeView(note: schulnote(fuerProzent: prozent), prozent: prozent,
                            punkte: punkte, moeglichePunkte: runde.count)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                Button("Noch einmal", systemImage: "arrow.counterclockwise") {
                    starte()
                }
            }

            if !falsche.isEmpty {
                Section("Diese Formen sitzen noch nicht") {
                    ForEach(falsche) { frage in
                        VStack(alignment: .leading) {
                            Text(frage.loesung)
                                .font(.headline)
                            Text("\(frage.lemma) · \(frage.beschreibung)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Ablauf

    private func starte() {
        runde = Array(fragen.shuffled().prefix(10))
        index = 0
        punkte = 0
        falsche = []
        vorbei = false
        leereEingabe()
    }

    private func leereEingabe() {
        eingabe = ""
        geprueft = false

        // Das Eingabefeld erscheint erst mit der neuen Frage wieder,
        // deshalb bekommt es den Cursor einen Augenblick später.
        Task {
            eingabeHatFokus = true
        }
    }

    private func pruefe(_ frage: Formfrage) {
        warRichtig = formIstRichtig(eingabe, loesung: frage.loesung)
        if warRichtig {
            spruch = lobSprueche.randomElement()!
            punkte += 1
        } else {
            spruch = tadelSprueche.randomElement()!
            falsche.append(frage)
        }
        geprueft = true
    }

    private func weiter() {
        if index + 1 < runde.count {
            index += 1
            leereEingabe()
        } else {
            vorbei = true
        }
    }
}

#Preview {
    NavigationStack {
        GrammatikView(bereich: .konjugationen)
    }
}
