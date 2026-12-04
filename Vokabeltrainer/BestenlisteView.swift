import SwiftUI
import Charts

/// Die Bestenliste mit einer Kategorie für die Vokabeltests und einer für jedes Spiel.
/// Bei den Tests stehen oben ein paar Kennzahlen und der Verlauf über die Zeit.
struct BestenlisteView: View {
    @Environment(VokabelStore.self) private var store

    enum Sortierung: String, CaseIterable {
        case beste = "Beste zuerst"
        case neueste = "Neueste zuerst"
    }

    /// Ein Testergebnis zusammen mit seinem Rang in der Bestenliste.
    struct Zeile: Identifiable {
        let rang: Int
        let ergebnis: Testergebnis

        var id: UUID {
            ergebnis.id
        }
    }

    /// Die Kategorien der Bestenliste: die Vokabeltests und jedes Spiel.
    enum Kategorie: Hashable {
        case tests
        case spiel(Spiel)

        static let alle: [Kategorie] = [.tests] + Spiel.allCases.map { .spiel($0) }

        var titel: String {
            switch self {
            case .tests: return "Vokabeltests"
            case .spiel(let spiel): return spiel.rawValue
            }
        }
    }

    /// Eine Spielrunde zusammen mit ihrem Rang.
    struct SpielZeile: Identifiable {
        let rang: Int
        let ergebnis: Spielergebnis

        var id: UUID {
            ergebnis.id
        }
    }

    /// Eine Spalte der Spieltabelle: Überschrift und der Text, der für eine Runde darin steht.
    struct Spalte: Identifiable {
        let titel: String
        let text: (Spielergebnis) -> String

        var id: String {
            titel
        }
    }

    @State private var kategorie = Kategorie.tests
    @State private var sortierung = Sortierung.beste

    var body: some View {
        VStack(spacing: 0) {
            Picker("Kategorie", selection: $kategorie) {
                ForEach(Kategorie.alle, id: \.self) { kategorie in
                    Text(kategorie.titel)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding()

            Group {
                switch kategorie {
                case .tests:
                    if store.testergebnisse.isEmpty {
                        ContentUnavailableView("Noch keine Ergebnisse", systemImage: "trophy",
                                               description: Text("Sobald du einen Vokabeltest abschließt, erscheint er hier."))
                    } else {
                        liste
                    }
                case .spiel(let spiel):
                    if spielZeilen(spiel).isEmpty {
                        ContentUnavailableView("Noch keine Ergebnisse", systemImage: spiel.symbol,
                                               description: Text("Sobald du eine Runde \(spiel.rawValue) zu Ende spielst, erscheint sie hier."))
                    } else {
                        spielListe(spiel)
                            .id(spiel)
                    }
                }
            }
            .frame(maxHeight: .infinity)
        }
        .navigationTitle("Bestenliste")
        // Die Tabellen haben viele Spalten.
        .fensterMindestens(breite: 1060, hoehe: 640)
    }

    // MARK: - Aufbau

    #if os(macOS)
    private var liste: some View {
        VStack(spacing: 16) {
            uebersicht
            sortierAuswahl
            Table(of: Zeile.self) {
                TableColumn("Rang") { zeile in
                    rangAnsicht(zeile.rang)
                }
                .width(60)
                TableColumn("Note") { zeile in
                    Text("\(zeile.ergebnis.note)")
                        .bold()
                        .foregroundStyle(notenFarbe(zeile.ergebnis.note))
                }
                .width(40)
                TableColumn("Prozent") { zeile in
                    Text("\(zeile.ergebnis.prozent) %")
                }
                .width(60)
                TableColumn("Punkte") { zeile in
                    Text("\(zeile.ergebnis.punkte) / \(zeile.ergebnis.moeglichePunkte)")
                }
                .width(70)
                TableColumn("Vokabeln") { zeile in
                    Text(vokabelText(zeile.ergebnis))
                }
                TableColumn("Kapitel") { zeile in
                    Text(zeile.ergebnis.kapitelText)
                }
                TableColumn("Richtung") { zeile in
                    Text(zeile.ergebnis.richtung)
                }
                TableColumn("Zeitpunkt") { zeile in
                    Text(zeile.ergebnis.datum.formatted(date: .numeric, time: .shortened))
                }
            } rows: {
                ForEach(zeilen) { zeile in
                    TableRow(zeile)
                        .contextMenu {
                            Button("Eintrag löschen", role: .destructive) {
                                store.loesche(zeile.ergebnis)
                            }
                        }
                }
            }
        }
        .padding([.horizontal, .bottom])
    }

    private func spielListe(_ spiel: Spiel) -> some View {
        VStack(spacing: 16) {
            spielUebersicht(spiel)
            sortierAuswahl
            Table(of: SpielZeile.self) {
                TableColumn("Rang") { zeile in
                    rangAnsicht(zeile.rang)
                }
                .width(60)
                TableColumnForEach(spalten(fuer: spiel)) { spalte in
                    TableColumn(spalte.titel) { zeile in
                        Text(spalte.text(zeile.ergebnis))
                    }
                }
            } rows: {
                ForEach(spielZeilen(spiel)) { zeile in
                    TableRow(zeile)
                        .contextMenu {
                            Button("Eintrag löschen", role: .destructive) {
                                store.loesche(zeile.ergebnis)
                            }
                        }
                }
            }
        }
        .padding([.horizontal, .bottom])
    }
    #else
    private func spielListe(_ spiel: Spiel) -> some View {
        let alleSpalten = spalten(fuer: spiel)

        return List {
            Section {
                spielUebersicht(spiel)
            }
            Section {
                sortierAuswahl
                ForEach(spielZeilen(spiel)) { zeile in
                    HStack(spacing: 12) {
                        rangAnsicht(zeile.rang)
                            .frame(width: 44, alignment: .leading)
                        // Die erste Spalte ist die wichtigste, die übrigen folgen klein darunter.
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(alleSpalten[0].titel): \(alleSpalten[0].text(zeile.ergebnis))")
                                .font(.headline)
                            Text(alleSpalten.dropFirst()
                                .map { "\($0.titel): \($0.text(zeile.ergebnis))" }
                                .joined(separator: " · "))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button("Löschen", role: .destructive) {
                            store.loesche(zeile.ergebnis)
                        }
                    }
                }
            }
        }
    }

    private var liste: some View {
        List {
            Section {
                uebersicht
            }
            Section {
                sortierAuswahl
                ForEach(zeilen) { zeile in
                    zeilenAnsicht(zeile)
                        .swipeActions {
                            Button("Löschen", role: .destructive) {
                                store.loesche(zeile.ergebnis)
                            }
                        }
                }
            }
        }
    }

    /// Auf dem iPhone ist für eine Tabelle kein Platz, deshalb steht jeder Test in einer eigenen Zeile.
    private func zeilenAnsicht(_ zeile: Zeile) -> some View {
        let ergebnis = zeile.ergebnis

        return HStack(spacing: 12) {
            rangAnsicht(zeile.rang)
                .frame(width: 44, alignment: .leading)
            Text("\(ergebnis.note)")
                .font(.title.bold())
                .foregroundStyle(notenFarbe(ergebnis.note))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(ergebnis.prozent) % · \(ergebnis.punkte) von \(ergebnis.moeglichePunkte) Punkten")
                    .font(.headline)
                Text("\(vokabelText(ergebnis)) Vokabeln · Kapitel \(ergebnis.kapitelText) · \(ergebnis.richtung)")
                    .font(.subheadline)
                Text(ergebnis.datum.formatted(date: .numeric, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    #endif

    // MARK: - Bausteine

    /// Kennzahlen und Verlauf aller Tests.
    private var uebersicht: some View {
        let ergebnisse = store.testergebnisse
        let bestes = ergebnisse.map { $0.prozent }.max() ?? 0
        let schnitt = ergebnisse.map { $0.prozent }.reduce(0, +) / max(ergebnisse.count, 1)

        return VStack(spacing: 12) {
            HStack {
                kennzahl("\(ergebnisse.count)", "Tests")
                kennzahl("\(schulnote(fuerProzent: bestes))", "Beste Note")
                kennzahl("\(bestes) %", "Bestes Ergebnis")
                kennzahl("\(schnitt) %", "Durchschnitt")
            }

            // Der Verlauf: jeder Punkt ist ein Test, von links (ältester) nach rechts (neuester).
            if ergebnisse.count > 1 {
                Chart(Array(ergebnisse.enumerated()), id: \.element.id) { nummer, ergebnis in
                    LineMark(x: .value("Test", nummer + 1), y: .value("Prozent", ergebnis.prozent))
                        .foregroundStyle(.secondary)
                    PointMark(x: .value("Test", nummer + 1), y: .value("Prozent", ergebnis.prozent))
                        .foregroundStyle(notenFarbe(ergebnis.note))
                }
                .chartYScale(domain: 0...100)
                .chartXScale(domain: 1...ergebnisse.count)
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(values: [0, 50, 100]) { wert in
                        AxisGridLine()
                        AxisValueLabel {
                            Text("\(wert.as(Int.self) ?? 0) %")
                        }
                    }
                }
                .frame(height: 130)

                Text("Verlauf vom ersten bis zum letzten Test")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func kennzahl(_ wert: String, _ name: String) -> some View {
        VStack(spacing: 2) {
            Text(wert)
                .font(.title2.bold())
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var sortierAuswahl: some View {
        Picker("Sortierung", selection: $sortierung) {
            ForEach(Sortierung.allCases, id: \.self) { sortierung in
                Text(sortierung.rawValue)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    /// Der Rang, für die ersten drei Plätze mit einer Medaille in Gold, Silber oder Bronze.
    private func rangAnsicht(_ rang: Int) -> some View {
        HStack(spacing: 4) {
            Text("\(rang).")
            if rang <= 3 {
                Image(systemName: "medal.fill")
                    .foregroundStyle([Color.yellow, .gray, .brown][rang - 1])
            }
        }
    }

    private func vokabelText(_ ergebnis: Testergebnis) -> String {
        ergebnis.vorzeitigBeendet ? "\(ergebnis.anzahlVokabeln) (abgebrochen)" : "\(ergebnis.anzahlVokabeln)"
    }

    // MARK: - Spiele

    /// Die Spalten eines Spiels. Die erste ist der Wert, nach dem die Rangfolge geht.
    private func spalten(fuer spiel: Spiel) -> [Spalte] {
        let kapitel = Spalte(titel: "Kapitel") { $0.kapitelText }
        let richtung = Spalte(titel: "Richtung") { $0.richtung }
        let zeit = Spalte(titel: "Zeit") { zeitText($0.dauer) }
        let zeitpunkt = Spalte(titel: "Zeitpunkt") { $0.datum.formatted(date: .numeric, time: .shortened) }

        switch spiel {
        case .memory:
            return [Spalte(titel: "Züge") { "\($0.zuege)" },
                    Spalte(titel: "Paare") { "\($0.anzahl)" },
                    zeit, kapitel, zeitpunkt]
        case .blitz:
            return [Spalte(titel: "Punkte") { "\($0.punkte)" },
                    Spalte(titel: "Fehler") { "\($0.fehler)" },
                    richtung, kapitel, zeitpunkt]
        case .galgen:
            return [Spalte(titel: "Wertung") { "\($0.punkte) %" },
                    Spalte(titel: "Note") { "\(schulnote(fuerProzent: $0.punkte))" },
                    Spalte(titel: "Gelöst") { "\($0.geloest) von \($0.anzahl)" },
                    Spalte(titel: "Falsche Buchstaben") { "\($0.fehler)" },
                    Spalte(titel: "Tipps") { "\($0.tipps)" },
                    zeit, richtung, kapitel, zeitpunkt]
        }
    }

    /// Ob Runde a in der Rangfolge vor Runde b steht.
    private func istBesser(_ a: Spielergebnis, als b: Spielergebnis, in spiel: Spiel) -> Bool {
        switch spiel {
        case .memory:
            // Weniger Züge pro Paar sind besser, bei Gleichstand die kürzere Zeit.
            if a.zuege * b.anzahl != b.zuege * a.anzahl {
                return a.zuege * b.anzahl < b.zuege * a.anzahl
            }
            return a.dauer < b.dauer
        case .blitz:
            // Mehr Punkte sind besser, bei Gleichstand weniger Fehler.
            if a.punkte != b.punkte {
                return a.punkte > b.punkte
            }
            return a.fehler < b.fehler
        case .galgen:
            // Die höhere Wertung ist besser, bei Gleichstand die kürzere Zeit.
            if a.punkte != b.punkte {
                return a.punkte > b.punkte
            }
            return a.dauer < b.dauer
        }
    }

    /// Die Runden eines Spiels mit ihrem Rang, in der gewählten Sortierung.
    private func spielZeilen(_ spiel: Spiel) -> [SpielZeile] {
        let rangfolge = store.spielergebnisse
            .filter { $0.spiel == spiel.rawValue }
            .sorted { istBesser($0, als: $1, in: spiel) }
        let mitRang = rangfolge.enumerated().map { SpielZeile(rang: $0.offset + 1, ergebnis: $0.element) }

        if sortierung == .neueste {
            return mitRang.sorted { $0.ergebnis.datum > $1.ergebnis.datum }
        }
        return mitRang
    }

    /// Kennzahlen eines Spiels: Anzahl der Runden und die beste Runde.
    private func spielUebersicht(_ spiel: Spiel) -> some View {
        let zeilen = spielZeilen(spiel)
        let beste = zeilen.first { $0.rang == 1 }?.ergebnis
        let hauptspalte = spalten(fuer: spiel)[0]

        return HStack {
            kennzahl("\(zeilen.count)", "Runden")
            if let beste {
                kennzahl(hauptspalte.text(beste), "Bestwert (\(hauptspalte.titel))")
                kennzahl(beste.datum.formatted(date: .numeric, time: .omitted), "Bestwert vom")
            }
        }
    }

    // MARK: - Rangfolge

    /// Die Ergebnisse mit ihrem Rang, in der gewählten Sortierung.
    /// Der Rang richtet sich nach den Prozent. Bei Gleichstand liegt der Test mit mehr Vokabeln vorn,
    /// danach der neuere.
    private var zeilen: [Zeile] {
        let rangfolge = store.testergebnisse.sorted { a, b in
            if a.prozent != b.prozent {
                return a.prozent > b.prozent
            }
            if a.anzahlVokabeln != b.anzahlVokabeln {
                return a.anzahlVokabeln > b.anzahlVokabeln
            }
            return a.datum > b.datum
        }
        let mitRang = rangfolge.enumerated().map { Zeile(rang: $0.offset + 1, ergebnis: $0.element) }

        if sortierung == .neueste {
            return mitRang.sorted { $0.ergebnis.datum > $1.ergebnis.datum }
        }
        return mitRang
    }
}

#Preview {
    NavigationStack {
        BestenlisteView()
    }
    .environment(VokabelStore())
}
