import SwiftUI

/// In welche Richtung getestet wird.
enum Richtung: String, CaseIterable {
    case lateinDeutsch = "Latein → Deutsch"
    case deutschLatein = "Deutsch → Latein"
    case gemischt = "Beides gemischt"
}

/// Ein lateinischer Spruch mit Übersetzung.
struct Spruch {
    let latein: String
    let deutsch: String
}

let lobSprueche = [
    Spruch(latein: "Optimē!", deutsch: "Bestens!"),
    Spruch(latein: "Rēctē!", deutsch: "Richtig!"),
    Spruch(latein: "Bene fēcistī!", deutsch: "Gut gemacht!"),
    Spruch(latein: "Euge!", deutsch: "Bravo!"),
    Spruch(latein: "Ēgregiē!", deutsch: "Hervorragend!"),
    Spruch(latein: "Pulchrē!", deutsch: "Schön!"),
    Spruch(latein: "Macte virtūte!", deutsch: "Bravo, weiter so!"),
]

let tadelSprueche = [
    Spruch(latein: "Asinus es!", deutsch: "Du bist ein Esel!"),
    Spruch(latein: "Errāvistī!", deutsch: "Du hast dich geirrt!"),
    Spruch(latein: "Minimē!", deutsch: "Keineswegs!"),
    Spruch(latein: "Falsum est!", deutsch: "Das ist falsch!"),
    Spruch(latein: "Ēheu!", deutsch: "O weh!"),
    Spruch(latein: "Stultē!", deutsch: "Wie töricht!"),
    Spruch(latein: "Errāre hūmānum est.", deutsch: "Irren ist menschlich."),
]

/// Vokabeltest: erst Einstellungen, dann die Fragen, am Ende Note und Fehlerübersicht.
struct VokabeltestView: View {
    @Environment(VokabelStore.self) private var store

    /// Alle Vokabeln, aus denen der Test zusammengestellt werden kann.
    let vokabeln: [Vokabel]
    /// Die Kapitel, die beim Öffnen schon ausgewählt sind.
    let vorauswahl: Set<Int>
    let zufaellig: Bool

    /// Die drei Abschnitte des Tests.
    enum Phase {
        case einstellungen
        case fragen
        case ergebnis
    }

    @State private var phase = Phase.einstellungen

    // Einstellungen
    @State private var richtung = Richtung.gemischt
    @State private var anzahl = 0 // 0 bedeutet "alle"
    @State private var gewaehlteKapitel: Set<Int> = []

    // Verlauf des Tests
    @State private var fragen: [Vokabel] = []
    @State private var index = 0
    @State private var frageRichtung = Richtung.lateinDeutsch
    @State private var eingabe = ""
    @State private var geprueft = false
    @State private var warRichtig = false
    @State private var spruch = lobSprueche[0]
    @State private var punkte = 0
    @State private var moeglichePunkte = 0

    /// 0 ist die Bedeutung bzw. Grundform, 1 bis 3 sind bei Verben die Stammformen.
    @State private var teil = 0
    @State private var fehlerBeiDieserVokabel = 0

    /// true, wenn bei der aktuellen Frage "Keine Ahnung!" gewählt wurde.
    @State private var hatAufgegeben = false

    @State private var fragtNachBeenden = false
    @State private var vorzeitigBeendet = false

    /// Wie viele Vokabeln in die Bewertung eingegangen sind.
    @State private var bewerteteVokabeln = 0

    /// Ob die erste Frage der aktuellen Vokabel (Bedeutung bzw. Grundform) richtig war.
    @State private var uebersetzungRichtig = false

    /// Für jede schon beantwortete Stammform der aktuellen Vokabel: richtig oder falsch.
    @State private var formErgebnisse: [Bool] = []

    /// true, solange das Lob für die vorige Stammform noch stehen bleiben soll.
    @State private var zeigeLob = false
    @State private var falscheVokabeln: [Vokabel] = []

    @FocusState private var eingabeHatFokus: Bool

    var body: some View {
        Group {
            switch phase {
            case .einstellungen:
                einstellungenAnsicht
            case .fragen:
                frageAnsicht(fragen[index])
                    .padding()
                    .frame(maxWidth: 500, maxHeight: .infinity, alignment: .top)
            case .ergebnis:
                ergebnisAnsicht
            }
        }
        .navigationTitle("Vokabeltest")
        // Die Auswertung mit Urkunde und Fehlerübersicht braucht mehr Platz als die Fragen.
        .fensterMindestens(breite: 760, hoehe: phase == .ergebnis ? 800 : 600)
        .toolbar {
            if phase == .fragen {
                ToolbarItem {
                    Button("Test beenden") {
                        fragtNachBeenden = true
                    }
                }
            }
        }
        .confirmationDialog("Test jetzt beenden und bewerten?", isPresented: $fragtNachBeenden) {
            Button("Beenden und bewerten") {
                beendeTestVorzeitig()
            }
            Button("Weitermachen", role: .cancel) {}
        } message: {
            Text("Bewertet wird nur, was du bis hierher beantwortet hast.")
        }
        .onAppear {
            gewaehlteKapitel = vorauswahl
        }
    }

    // MARK: - Einstellungen

    private var einstellungenAnsicht: some View {
        Form {
            Section("Kapitel") {
                KapitelSchalter(kapitel: vorhandeneKapitel, gewaehlt: $gewaehlteKapitel)
            }

            Section("Test") {
                Picker("Richtung", selection: $richtung) {
                    ForEach(Richtung.allCases, id: \.self) { richtung in
                        Text(richtung.rawValue)
                    }
                }

                Picker("Anzahl der Vokabeln", selection: $anzahl) {
                    // 10, 20, 30 … solange so viele Vokabeln vorhanden sind
                    ForEach(Array(stride(from: 10, to: verfuegbareVokabeln.count, by: 10)), id: \.self) { zahl in
                        Text("\(zahl)").tag(zahl)
                    }
                    Text("Alle (\(verfuegbareVokabeln.count))").tag(0)
                }
            }

            Button("Test starten") {
                starteTest()
            }
            .buttonStyle(.borderedProminent)
            .disabled(verfuegbareVokabeln.isEmpty)
        }
        .formStyle(.grouped)
        .pickerStyle(.menu)
        .onChange(of: gewaehlteKapitel) {
            // Falls die gewählte Anzahl mit weniger Kapiteln nicht mehr möglich ist
            if anzahl >= verfuegbareVokabeln.count {
                anzahl = 0
            }
        }
    }

    /// Die Kapitel, aus denen überhaupt Vokabeln vorhanden sind.
    private var vorhandeneKapitel: [Int] {
        Set(vokabeln.map { $0.chapter }).sorted()
    }

    /// Die Vokabeln aus den ausgewählten Kapiteln.
    private var verfuegbareVokabeln: [Vokabel] {
        vokabeln.filter { gewaehlteKapitel.contains($0.chapter) }
    }

    // MARK: - Fragen

    private func frageAnsicht(_ karte: Vokabel) -> some View {
        VStack(spacing: 20) {
            ProgressView(value: Double(index), total: Double(fragen.count))

            Text("Frage \(index + 1) von \(fragen.count) · \(punkte) Punkte")
                .foregroundStyle(.secondary)

            if teil == 0 {
                // Zuerst die Bedeutung bzw. die lateinische Grundform
                Text(frageRichtung.rawValue)
                    .foregroundStyle(.secondary)
                Text(frageRichtung == .lateinDeutsch ? karte.latin : karte.german)
                    .font(.title)
            } else {
                // Danach bei Verben die Stammformen, eine nach der anderen
                Text("Stammform \(teil) von \(karte.abfragbareStammformen.count)")
                    .foregroundStyle(.secondary)
                Text(karte.latin)
                    .font(.title)

                // Die Übersetzung und die schon beantworteten Stammformen bleiben als Zeilen stehen.
                Label("Übersetzung: \(karte.german)",
                      systemImage: uebersetzungRichtig ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(uebersetzungRichtig ? .green : .red)
                ForEach(0..<formErgebnisse.count, id: \.self) { nummer in
                    Label("\(formenName(karte, teil: nummer + 1)): \(formenLoesung(karte, teil: nummer + 1))",
                          systemImage: formErgebnisse[nummer] ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(formErgebnisse[nummer] ? .green : .red)
                }

                // Das Lob für die letzte richtige Form bleibt sichtbar, während die nächste gefragt wird.
                if zeigeLob && !geprueft {
                    Text("\(spruch.latein) +1 Punkt")
                        .font(.headline)
                        .foregroundStyle(.green)
                }

                Text("Wie lautet das \(formenName(karte, teil: teil))?")
                    .font(.title3)
            }

            // Das Eingabefeld gibt es nur, solange noch eine Antwort erwartet wird.
            // Sobald die Lösung dasteht, würde eine Eingabe nichts mehr ändern.
            if !geprueft {
                TextField(platzhalter(karte), text: $eingabe)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    .focused($eingabeHatFokus)
                    .onSubmit {
                        pruefe(karte)
                    }
            }

            if geprueft {
                loesungAnsicht(karte)

                // Nach der letzten Stammform: kurze Bilanz für das ganze Verb
                if teil > 0 && teil == karte.abfragbareStammformen.count {
                    verbBilanz(karte)
                }

                // Ohne Eingabefeld führt die Eingabetaste über diesen Knopf weiter.
                Button(weiterTitel(karte)) {
                    weiter(karte)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            } else {
                HStack {
                    Button("Keine Ahnung!") {
                        gibAuf()
                    }
                    .buttonStyle(.bordered)
                    .keyboardShortcut(.cancelAction) // Esc-Taste

                    Button("Prüfen") {
                        pruefe(karte)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .multilineTextAlignment(.center)
    }

    /// Der Name einer abgefragten Stammform, z. B. "Perfekt". Teil 1 ist die erste Stammform.
    private func formenName(_ karte: Vokabel, teil: Int) -> String {
        let nummer = karte.abfragbareStammformen[teil - 1]
        return nummer < stammformenNamen.count ? stammformenNamen[nummer] : "\(nummer + 1). Form"
    }

    /// Die richtige Lösung einer abgefragten Stammform, z. B. "tacuī".
    private func formenLoesung(_ karte: Vokabel, teil: Int) -> String {
        karte.stammformen[karte.abfragbareStammformen[teil - 1]]
    }

    private func platzhalter(_ karte: Vokabel) -> String {
        if teil > 0 {
            return formenName(karte, teil: teil)
        }
        return frageRichtung == .lateinDeutsch ? "Deutsche Bedeutung" : "Lateinische Grundform"
    }

    private func weiterTitel(_ karte: Vokabel) -> String {
        if teil < karte.abfragbareStammformen.count {
            return "Weiter zu den Stammformen"
        }
        return index + 1 < fragen.count ? "Nächste Vokabel" : "Zur Auswertung"
    }

    /// Die Bilanz eines Verbs auf Latein, z. B. "Paene omnia! 3 / 4".
    private func verbBilanz(_ karte: Vokabel) -> some View {
        // Die letzte Stammform steht noch nicht in formErgebnisse, deshalb kommt warRichtig dazu.
        let formenRichtig = formErgebnisse.filter { $0 }.count + (warRichtig ? 1 : 0)
        let formenGesamt = karte.abfragbareStammformen.count
        let richtig = formenRichtig + (uebersetzungRichtig ? 1 : 0)
        let gesamt = formenGesamt + 1
        let urteil = bilanzSpruch(richtig: richtig, gesamt: gesamt)

        return VStack(spacing: 4) {
            Text("\(urteil.latein) \(richtig) / \(gesamt)")
                .font(.title2.bold())
            Text(urteil.deutsch)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Übersetzung \(uebersetzungRichtig ? "richtig" : "falsch") · \(formenRichtig) von \(formenGesamt) Stammformen richtig")
                .font(.subheadline)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
    }

    private func bilanzSpruch(richtig: Int, gesamt: Int) -> Spruch {
        if richtig == gesamt {
            return Spruch(latein: "Omnia rēctē!", deutsch: "Alles richtig!")
        }
        if richtig == 0 {
            return Spruch(latein: "Nihil rēctē!", deutsch: "Nichts richtig!")
        }
        if richtig == gesamt - 1 {
            return Spruch(latein: "Paene omnia!", deutsch: "Fast alles!")
        }
        if richtig * 2 >= gesamt {
            return Spruch(latein: "Dīmidium tenēs.", deutsch: "Die Hälfte hast du.")
        }
        return Spruch(latein: "Parum est.", deutsch: "Das ist zu wenig.")
    }

    private func loesungAnsicht(_ karte: Vokabel) -> some View {
        VStack(spacing: 8) {
            // Lob oder Tadel auf Latein
            Label(spruch.latein, systemImage: warRichtig ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.title2.bold())
                .foregroundStyle(warRichtig ? .green : .red)
            Text(spruch.deutsch)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(warRichtig ? "+1 Punkt" : "Kein Punkt")
                .font(.caption.bold())

            Divider()

            if teil == 0 {
                // Die Stammformen werden hier noch nicht verraten.
                Text(karte.latin)
                    .font(.headline)
                Text(karte.german)
                if !karte.note.isEmpty {
                    Text(karte.note)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("\(formenName(karte, teil: teil)): \(formenLoesung(karte, teil: teil))")
                    .font(.headline)
            }

            if !warRichtig && !hatAufgegeben {
                // Das Eingabefeld ist weg, deshalb steht die eigene Antwort hier zum Vergleich.
                Text("Deine Antwort: \(eingabe.isEmpty ? "–" : eingabe)")
                    .foregroundStyle(.secondary)

                Button("Trotzdem richtig") {
                    warRichtig = true
                    spruch = lobSprueche.randomElement()!
                    punkte += 1
                    fehlerBeiDieserVokabel -= 1
                }
                .buttonStyle(.bordered)
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Ergebnis

    private var ergebnisAnsicht: some View {
        List {
            Section {
                UrkundeView(note: schulnote(fuerProzent: prozent), prozent: prozent,
                            punkte: punkte, moeglichePunkte: moeglichePunkte,
                            hinweis: vorzeitigBeendet ? "Vorzeitig beendet bei Frage \(index + 1) von \(fragen.count)" : nil)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                if !falscheVokabeln.isEmpty {
                    Button("Fehler wiederholen (\(falscheVokabeln.count))", systemImage: "arrow.counterclockwise") {
                        starteTest(mit: falscheVokabeln)
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button("Neuer Test", systemImage: "plus") {
                    // Falls inzwischen weniger Vokabeln übrig sind als zuletzt gewählt
                    if anzahl >= verfuegbareVokabeln.count {
                        anzahl = 0
                    }
                    phase = .einstellungen
                }
            } footer: {
                Text("Das Ergebnis steht jetzt in der Bestenliste.")
            }

            if falscheVokabeln.isEmpty {
                Section {
                    Label("Kein einziger Fehler. Optimē!", systemImage: "laurel.leading")
                }
            } else {
                Section {
                    ForEach(falscheVokabeln) { vokabel in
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
                    }
                } header: {
                    Text("Diese Vokabeln sitzen noch nicht")
                } footer: {
                    Text("Sie stehen jetzt in der Fehlerliste. Du findest sie in der Kapitelauswahl unter „Wiederholen“.")
                }
            }
        }
    }

    /// Anteil der erreichten Punkte in Prozent, gerundet.
    private var prozent: Int {
        if moeglichePunkte == 0 {
            return 0
        }
        return Int((Double(punkte) / Double(moeglichePunkte) * 100).rounded())
    }

    // MARK: - Ablauf

    /// Startet einen Test nach den Einstellungen oder, falls angegeben, genau mit diesen Vokabeln
    /// (für "Fehler wiederholen").
    private func starteTest(mit wiederholung: [Vokabel]? = nil) {
        var auswahl = wiederholung ?? verfuegbareVokabeln

        // Bei einer begrenzten Anzahl wird immer zufällig aus allen gewählten Kapiteln gezogen.
        // filter behält dabei die ursprüngliche Reihenfolge.
        if wiederholung == nil && anzahl > 0 && anzahl < auswahl.count {
            let gezogeneIDs = Set(auswahl.shuffled().prefix(anzahl).map { $0.id })
            auswahl = auswahl.filter { gezogeneIDs.contains($0.id) }
        }

        fragen = zufaellig ? auswahl.shuffled() : auswahl
        index = 0
        punkte = 0
        falscheVokabeln = []
        vorzeitigBeendet = false

        // Jede Vokabel bringt einen Punkt, bei Verben kommt einer pro Stammform dazu.
        moeglichePunkte = 0
        for vokabel in fragen {
            moeglichePunkte += 1 + vokabel.abfragbareStammformen.count
        }

        bereiteVokabelVor()
        phase = .fragen
    }

    /// Beginnt eine neue Vokabel und legt ihre Richtung fest.
    private func bereiteVokabelVor() {
        teil = 0
        fehlerBeiDieserVokabel = 0
        formErgebnisse = []
        if richtung == .gemischt {
            frageRichtung = Bool.random() ? .lateinDeutsch : .deutschLatein
        } else {
            frageRichtung = richtung
        }
        leereEingabe()
    }

    private func leereEingabe() {
        eingabe = ""
        geprueft = false
        hatAufgegeben = false
        zeigeLob = false

        // Das Eingabefeld erscheint erst mit der neuen Frage wieder,
        // deshalb bekommt es den Cursor einen Augenblick später.
        Task {
            eingabeHatFokus = true
        }
    }

    /// "Keine Ahnung!": zählt als Fehler, zeigt aber gleich die Lösung und tadelt nicht.
    private func gibAuf() {
        warRichtig = false
        hatAufgegeben = true
        spruch = Spruch(latein: "Nunc disce!", deutsch: "Dann lerne es jetzt!")
        fehlerBeiDieserVokabel += 1
        geprueft = true
        eingabeHatFokus = true
    }

    private func pruefe(_ karte: Vokabel) {
        if teil > 0 {
            warRichtig = karte.istRichtigeStammform(eingabe, nummer: karte.abfragbareStammformen[teil - 1])
        } else if frageRichtung == .lateinDeutsch {
            warRichtig = karte.istRichtigeDeutscheAntwort(eingabe)
        } else {
            warRichtig = karte.istRichtigeLateinischeAntwort(eingabe)
        }

        if warRichtig {
            spruch = lobSprueche.randomElement()!
            punkte += 1
        } else {
            spruch = tadelSprueche.randomElement()!
            fehlerBeiDieserVokabel += 1
        }
        geprueft = true
        eingabeHatFokus = true

        // Eine richtige Stammform führt ohne weiteren Klick zur nächsten; das Lob bleibt stehen.
        if warRichtig && teil > 0 && teil < karte.abfragbareStammformen.count {
            geheZurNaechstenStammform()
            zeigeLob = true
        }
    }

    /// Merkt sich das Ergebnis der aktuellen Stammform und fragt die nächste ab.
    private func geheZurNaechstenStammform() {
        if teil > 0 {
            formErgebnisse.append(warRichtig)
        } else {
            uebersetzungRichtig = warRichtig
        }
        teil += 1
        leereEingabe()
    }

    /// Bricht den Test ab und bewertet nur die bis dahin beantworteten Fragen.
    private func beendeTestVorzeitig() {
        let karte = fragen[index]

        // So viele Teilfragen der aktuellen Vokabel sind schon beantwortet.
        let beantworteteTeile = teil + (geprueft ? 1 : 0)

        // Noch gar nichts beantwortet: Dann gibt es nichts zu bewerten.
        if index == 0 && beantworteteTeile == 0 {
            phase = .einstellungen
            return
        }

        // Die möglichen Punkte neu zählen: alle fertigen Vokabeln und der angefangene Teil der aktuellen.
        moeglichePunkte = beantworteteTeile
        for vokabel in fragen.prefix(index) {
            moeglichePunkte += 1 + vokabel.abfragbareStammformen.count
        }

        if fehlerBeiDieserVokabel > 0 {
            falscheVokabeln.append(karte)
            store.merkeFehler(karte)
        } else if beantworteteTeile == 1 + karte.abfragbareStammformen.count {
            store.setze(karte, gelernt: true)
        }

        vorzeitigBeendet = true
        bewerteteVokabeln = index + (beantworteteTeile > 0 ? 1 : 0)
        schliesseTestAb()
    }

    /// Trägt das Ergebnis in die Bestenliste ein und zeigt die Auswertung.
    private func schliesseTestAb() {
        let bewertet = fragen.prefix(bewerteteVokabeln)
        store.merke(Testergebnis(punkte: punkte,
                                 moeglichePunkte: moeglichePunkte,
                                 anzahlVokabeln: bewerteteVokabeln,
                                 kapitel: Set(bewertet.map { $0.chapter }).sorted(),
                                 richtung: richtung.rawValue,
                                 vorzeitigBeendet: vorzeitigBeendet))
        phase = .ergebnis
    }

    /// Geht zur nächsten Stammform, zur nächsten Vokabel oder zur Auswertung.
    private func weiter(_ karte: Vokabel) {
        if teil < karte.abfragbareStammformen.count {
            geheZurNaechstenStammform()
            return
        }

        // Die Vokabel ist fertig: Nur wer alles wusste, hat sie gelernt.
        if fehlerBeiDieserVokabel == 0 {
            store.setze(karte, gelernt: true)
        } else {
            falscheVokabeln.append(karte)
            store.merkeFehler(karte)
        }

        if index + 1 < fragen.count {
            index += 1
            bereiteVokabelVor()
        } else {
            bewerteteVokabeln = fragen.count
            schliesseTestAb()
        }
    }
}

#Preview {
    let store = VokabelStore()
    NavigationStack {
        VokabeltestView(vokabeln: store.vokabeln, vorauswahl: [1], zufaellig: true)
    }
    .environment(store)
}
