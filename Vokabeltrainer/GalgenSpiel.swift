import SwiftUI

/// Galgenmännchen: Die Lösung wird Buchstabe für Buchstabe eingetippt.
/// Jeder falsche Buchstabe zeichnet ein weiteres Stück, jedes fehlerfrei gelöste Wort nimmt eines wieder weg.
/// Die Zeichnung bleibt über die ganze Runde stehen. Beim letzten Teil ist das Spiel aus.
struct GalgenSpiel: View {
    @Environment(VokabelStore.self) private var store

    let vokabeln: [Vokabel]
    let richtung: Richtung

    /// Ein Wort der Runde mit seiner Richtung und allen Antworten, die gelten.
    struct Aufgabe {
        let vokabel: Vokabel
        let richtung: Richtung
        /// Alle richtigen Antworten, z. B. "berichtigen" und "verbessern".
        /// Die erste steht am Anfang als Striche da.
        let loesungen: [[Character]]
    }

    @State private var aufgaben: [Aufgabe] = []
    @State private var index = 0
    /// Welche der möglichen Antworten gerade als Striche angezeigt wird.
    @State private var kandidat = 0
    /// Die bisher richtig getippten Buchstaben des aktuellen Worts (vereinfacht, ohne Makrons).
    @State private var getippt: [String] = []
    /// Die Anzahl der gezeichneten Teile am Galgen. Sie gilt für die ganze Runde.
    @State private var fehler = 0
    /// Die falsch getippten Buchstaben des aktuellen Worts.
    @State private var falscheBuchstaben: [String] = []
    @State private var geloesteWoerter = 0
    @State private var vorbei = false

    // Für die Auswertung am Ende der Runde
    @State private var richtigeBuchstaben = 0
    @State private var falscheGesamt = 0
    @State private var tipps = 0
    @State private var fehlerfreieWoerter = 0
    /// Ob beim aktuellen Wort schon ein Fehler gemacht oder ein Tipp benutzt wurde.
    @State private var wortHatFehler = false
    @State private var start = Date()
    @State private var dauer = 0

    /// Nimmt die Tastatureingaben entgegen und wird nach jedem Buchstaben wieder geleert.
    @State private var eingabe = ""
    @FocusState private var eingabeHatFokus: Bool

    private let farbe = Spiel.galgen.farbe

    private var verloren: Bool {
        fehler >= GalgenTeil.anzahl
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if vorbei {
                    auswertung
                } else if index < aufgaben.count {
                    aufgabenAnsicht(aufgaben[index])
                }
            }
            .multilineTextAlignment(.center)
            .padding()
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            if aufgaben.isEmpty {
                starte()
            }
        }
        .fensterMindestens(breite: 760, hoehe: 800)
    }

    private func aufgabenAnsicht(_ aufgabe: Aufgabe) -> some View {
        let geloest = istGeloest(aufgabe)
        let wortFertig = geloest || verloren

        return VStack(spacing: 16) {
            ProgressView(value: Double(index), total: Double(aufgaben.count))
                .tint(farbe)
            Text("Wort \(index + 1) von \(aufgaben.count) · \(geloesteWoerter) gelöst · Galgen \(fehler) von \(GalgenTeil.anzahl)")
                .foregroundStyle(.secondary)

            Text(aufgabe.richtung.rawValue)
                .foregroundStyle(.secondary)
            Text(aufgabe.richtung == .lateinDeutsch ? aufgabe.vokabel.latin : aufgabe.vokabel.german)
                .font(.title)

            GalgenZeichnung(fehler: fehler)
                .frame(width: 200, height: 200)

            // Die Lösung: getippte Buchstaben stehen da, die übrigen sind Striche.
            Text(anzeige(aufgabe, allesZeigen: verloren))
                .font(.system(size: 30, weight: .semibold, design: .monospaced))
                .foregroundStyle(geloest ? .green : verloren ? .red : .primary)

            if !falscheBuchstaben.isEmpty {
                Text("Falsch: \(falscheBuchstaben.joined(separator: " "))")
                    .foregroundStyle(.secondary)
            }

            // Das Eingabefeld selbst ist unsichtbar: Es fängt nur die Tasten ab.
            // Auf dem iPhone sorgt es dafür, dass die Tastatur erscheint.
            eingabeFeld
                .onChange(of: eingabe) {
                    for buchstabe in eingabe where buchstabe.isLetter {
                        tippe(buchstabe)
                    }
                    if !eingabe.isEmpty {
                        eingabe = ""
                    }
                }
                .onSubmit {
                    // Eingabetaste: nach einem fertigen Wort weiter zum nächsten.
                    if wortFertig {
                        weiter()
                    }
                    eingabeHatFokus = true
                }

            if wortFertig {
                VStack(spacing: 6) {
                    Label(geloest ? "Rēctē!" : "Āctum est!",
                          systemImage: geloest ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(geloest ? .green : .red)
                    Text(geloest ? (wortHatFehler ? "Gelöst, aber nicht fehlerfrei: Der Galgen bleibt, wie er ist."
                                                  : "Fehlerfrei! Dafür verschwindet ein Teil vom Galgen.")
                                 : "Es ist aus!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(aufgabe.vokabel.latin)
                        .font(.headline)
                    if !aufgabe.vokabel.forms.isEmpty {
                        Text(aufgabe.vokabel.forms)
                            .foregroundStyle(.secondary)
                    }
                    Text(aufgabe.vokabel.german)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))

                Button(!verloren && index + 1 < aufgaben.count ? "Nächstes Wort" : "Zur Auswertung") {
                    weiter()
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("Tippe den nächsten Buchstaben auf der Tastatur.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button("Tipp", systemImage: "lightbulb") {
                    gibTipp(aufgabe)
                }
                .buttonStyle(.bordered)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            // Ein Tippen irgendwo ins Spiel holt die Tastatur zurück.
            eingabeHatFokus = true
        }
    }

    private var eingabeFeld: some View {
        TextField("", text: $eingabe)
            .autocorrectionDisabled()
            #if os(iOS)
            .textInputAutocapitalization(.never)
            #endif
            .textFieldStyle(.plain)
            .focused($eingabeHatFokus)
            .frame(width: 1, height: 1)
            .opacity(0.01)
            .accessibilityLabel("Buchstaben eingeben")
    }

    /// Die angezeigte Antwort mit Strichen für die noch fehlenden Buchstaben, z. B. "d a s   A u _ _".
    private func anzeige(_ aufgabe: Aufgabe, allesZeigen: Bool) -> String {
        var zeichen: [String] = []
        var buchstabenBisher = 0
        for buchstabe in aufgabe.loesungen[kandidat] {
            if !buchstabe.isLetter {
                zeichen.append(String(buchstabe))
                continue
            }
            zeichen.append(allesZeigen || buchstabenBisher < getippt.count ? String(buchstabe) : "_")
            buchstabenBisher += 1
        }
        return zeichen.joined(separator: " ")
    }

    // MARK: - Mehrere richtige Antworten

    /// Die Buchstaben einer Antwort, so wie sie getippt werden: ohne Leerzeichen und Satzzeichen,
    /// ohne Makrons und Umlautpunkte, alles klein.
    private func tasten(_ loesung: [Character]) -> [String] {
        loesung.filter { $0.isLetter }.map { String($0).vereinfacht }
    }

    /// Ob eine Antwort mit den bisher getippten Buchstaben anfängt.
    /// hasPrefix, weil aus "ß" beim Vereinfachen "ss" werden kann.
    private func passt(_ loesung: [Character], zu tippfolge: [String]) -> Bool {
        let noetig = tasten(loesung)
        if tippfolge.count > noetig.count {
            return false
        }
        return zip(noetig, tippfolge).allSatisfy { $0.hasPrefix($1) }
    }

    private func istGeloest(_ aufgabe: Aufgabe) -> Bool {
        getippt.count >= tasten(aufgabe.loesungen[kandidat]).count
    }

    /// Alle Antworten, die für eine Vokabel gelten. Die erste wird zu Beginn als Striche angezeigt.
    private func loesungen(fuer vokabel: Vokabel, richtung: Richtung) -> [[Character]] {
        var texte: [String] = []

        if richtung == .lateinDeutsch {
            // Jede einzelne Bedeutung zählt. Bei Nomen steht die Fassung ohne Artikel vorn,
            // damit für den Artikel keine Striche erscheinen ("Auge" statt "das Auge").
            // Wer den Artikel trotzdem tippt, macht damit keinen Fehler.
            let bedeutungen = [vokabel.eineBedeutung]
                + vokabel.deutscheBedeutungen.filter { !$0.hasPrefix("-") && !$0.hasSuffix("-") }
            for bedeutung in bedeutungen {
                for artikel in ["der ", "die ", "das ", "ein ", "eine "] where bedeutung.lowercased().hasPrefix(artikel) {
                    texte.append(String(bedeutung.dropFirst(artikel.count)))
                }
                texte.append(bedeutung)
            }
        } else {
            // Auch andere lateinische Wörter mit genau derselben deutschen Bedeutung sind richtig.
            let gleichbedeutend = store.vokabeln.filter {
                $0.id != vokabel.id && $0.german.vereinfacht == vokabel.german.vereinfacht
            }
            texte = [vokabel.lateinKurz] + gleichbedeutend.map { $0.lateinKurz }
        }

        // Doppelte und leere Antworten aussortieren.
        var ergebnis: [[Character]] = []
        var bekannt: Set<String> = []
        for text in texte {
            let schluessel = tasten(Array(text)).joined()
            if !schluessel.isEmpty && !bekannt.contains(schluessel) {
                bekannt.insert(schluessel)
                ergebnis.append(Array(text))
            }
        }
        return ergebnis
    }

    // MARK: - Ablauf

    /// Stellt eine neue Runde mit bis zu zehn Wörtern zusammen.
    private func starte() {
        var neueAufgaben: [Aufgabe] = []
        for vokabel in vokabeln.shuffled() where neueAufgaben.count < 10 {
            var wortRichtung = richtung
            if richtung == .gemischt {
                wortRichtung = Bool.random() ? .lateinDeutsch : .deutschLatein
            }
            let antworten = loesungen(fuer: vokabel, richtung: wortRichtung)

            // Sehr lange Lösungen sind zu mühsam zu tippen.
            if let erste = antworten.first, tasten(erste).count >= 2, tasten(erste).count <= 20 {
                neueAufgaben.append(Aufgabe(vokabel: vokabel, richtung: wortRichtung, loesungen: antworten))
            }
        }

        // Falls nur sehr lange Lösungen zur Auswahl stehen, kommen eben die lateinischen Wörter dran.
        if neueAufgaben.isEmpty {
            for vokabel in vokabeln.shuffled().prefix(10) {
                neueAufgaben.append(Aufgabe(vokabel: vokabel, richtung: .deutschLatein,
                                            loesungen: [Array(vokabel.lateinKurz)]))
            }
        }

        aufgaben = neueAufgaben
        index = 0
        fehler = 0
        geloesteWoerter = 0
        richtigeBuchstaben = 0
        falscheGesamt = 0
        tipps = 0
        fehlerfreieWoerter = 0
        start = Date()
        vorbei = false
        bereiteWortVor()
    }

    /// Beginnt ein neues Wort. Der Galgen bleibt dabei so stehen, wie er ist.
    private func bereiteWortVor() {
        kandidat = 0
        getippt = []
        falscheBuchstaben = []
        wortHatFehler = false

        // Das Eingabefeld gibt es erst, wenn das Wort angezeigt wird,
        // deshalb bekommt es den Cursor einen Augenblick später.
        Task {
            eingabeHatFokus = true
        }
    }

    private func tippe(_ buchstabe: Character) {
        if vorbei || index >= aufgaben.count {
            return
        }
        let aufgabe = aufgaben[index]
        let taste = String(buchstabe).vereinfacht
        if taste.isEmpty || verloren || istGeloest(aufgabe) {
            return
        }

        let versuch = getippt + [taste]
        if passt(aufgabe.loesungen[kandidat], zu: versuch) {
            getippt = versuch
        } else if let andere = aufgabe.loesungen.firstIndex(where: { passt($0, zu: versuch) }) {
            // Der Buchstabe passt zu einer anderen richtigen Antwort: Dann wird ab jetzt diese angezeigt.
            kandidat = andere
            getippt = versuch
        } else {
            fehler += 1
            falscheGesamt += 1
            wortHatFehler = true
            falscheBuchstaben.append(String(buchstabe).lowercased())
            return
        }
        richtigeBuchstaben += 1
        belohneFallsGeloest(aufgabe)
    }

    /// Für jedes Wort, das ganz ohne Fehler und ohne Tipp gelöst wurde, verschwindet wieder
    /// ein Teil vom Galgen. Danach geht es nach einer kurzen Pause von selbst zum nächsten Wort.
    private func belohneFallsGeloest(_ aufgabe: Aufgabe) {
        if !istGeloest(aufgabe) {
            return
        }
        geloesteWoerter += 1
        if !wortHatFehler {
            fehlerfreieWoerter += 1
            fehler = max(0, fehler - 1)
        }

        let wort = index
        Task {
            try? await Task.sleep(for: .seconds(2))
            // Nur, wenn inzwischen nicht schon von Hand weitergeschaltet wurde.
            if index == wort && !vorbei {
                weiter()
            }
        }
    }

    /// Setzt den nächsten Buchstaben ein. Das kostet ein Teil am Galgen.
    private func gibTipp(_ aufgabe: Aufgabe) {
        if verloren || istGeloest(aufgabe) {
            return
        }
        fehler += 1
        tipps += 1
        wortHatFehler = true
        // Das letzte Teil gibt keinen Buchstaben mehr, dann ist das Spiel aus.
        if !verloren {
            getippt.append(tasten(aufgabe.loesungen[kandidat])[getippt.count])
            belohneFallsGeloest(aufgabe)
        }
        eingabeHatFokus = true
    }

    private func weiter() {
        if !verloren && index + 1 < aufgaben.count {
            index += 1
            bereiteWortVor()
        } else {
            dauer = Int(Date().timeIntervalSince(start))
            vorbei = true

            // Die Runde kommt in die Bestenliste.
            store.merke(Spielergebnis(spiel: Spiel.galgen.rawValue,
                                      kapitel: Set(aufgaben.map { $0.vokabel.chapter }).sorted(),
                                      richtung: richtung.rawValue,
                                      punkte: wertung, fehler: falscheGesamt, anzahl: aufgaben.count,
                                      geloest: geloesteWoerter, tipps: tipps, dauer: dauer))
        }
    }

    // MARK: - Auswertung

    /// Anteil der richtigen Buchstaben an allen Versuchen, in Prozent. Tipps zählen wie Fehler.
    private var trefferquote: Int {
        let versuche = richtigeBuchstaben + falscheGesamt + tipps
        if versuche == 0 {
            return 0
        }
        return Int((Double(richtigeBuchstaben) / Double(versuche) * 100).rounded())
    }

    /// Die Wertung für die Note: Trefferquote mal Anteil der gelösten Wörter.
    /// Wer alle Wörter löst, bekommt also genau seine Trefferquote.
    private var wertung: Int {
        if aufgaben.isEmpty {
            return 0
        }
        return Int((Double(trefferquote) * Double(geloesteWoerter) / Double(aufgaben.count)).rounded())
    }

    private var auswertung: some View {
        let note = schulnote(fuerProzent: wertung)
        let notenfarbe = notenFarbe(note)
        // Eine Medaille gibt es für die Noten 1 bis 3, aber nur, wenn die Figur nicht hängt.
        let medaille = !verloren && note <= 3

        var spruch = Spruch(latein: "Servātus es!", deutsch: "Du bist gerettet!")
        if verloren {
            spruch = Spruch(latein: "Āctum est!", deutsch: "Es ist aus!")
        } else if note == 1 {
            spruch = Spruch(latein: "Optimē!", deutsch: "Bestens!")
        } else if note == 2 {
            spruch = Spruch(latein: "Bene fēcistī!", deutsch: "Gut gemacht!")
        }

        return VStack(spacing: 10) {
            if medaille {
                Image(systemName: "medal.fill")
                    .font(.system(size: 60))
                    .foregroundStyle([Color.yellow, .gray, .brown][note - 1])
                Text(["Goldmedaille", "Silbermedaille", "Bronzemedaille"][note - 1])
                    .font(.headline)
            } else {
                Image(systemName: verloren ? "xmark.seal.fill" : "checkmark.seal.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(notenfarbe)
            }

            Text(spruch.latein)
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundStyle(notenfarbe)
            Text(spruch.deutsch)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Note \(note) · \(notenName(note))")
                .font(.title2.bold())

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
                kennzahl("\(geloesteWoerter) von \(aufgaben.count)", "Wörter gelöst")
                kennzahl("\(fehlerfreieWoerter)", "davon ohne Fehler")
                kennzahl("\(trefferquote) %", "Trefferquote")
                kennzahl("\(falscheGesamt)", "falsche Buchstaben")
                kennzahl("\(tipps)", "Tipps benutzt")
                kennzahl("\(fehler) von \(GalgenTeil.anzahl)", "Galgen am Ende")
                kennzahl(zeitText(dauer), "Zeit in Minuten")
                kennzahl("\(wertung) %", "Wertung")
            }
            .padding(.vertical, 6)

            Text("Die Wertung ist die Trefferquote mal dem Anteil der gelösten Wörter. Aus ihr ergibt sich die Note.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("Noch einmal", systemImage: "arrow.counterclockwise") {
                starte()
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(notenfarbe.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            // Bei einer 1 oder 2 regnet es Konfetti.
            if medaille && note <= 2 {
                Konfetti()
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    private func kennzahl(_ wert: String, _ name: String) -> some View {
        VStack(spacing: 2) {
            Text(wert)
                .font(.title3.bold())
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.background.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Die Zeichnung: Mit jedem Fehler kommt ein Teil dazu. Mit dem letzten Teil wird alles rot,
/// und die Figur zappelt am Seil.
struct GalgenZeichnung: View {
    let fehler: Int

    private var verloren: Bool {
        fehler >= GalgenTeil.anzahl
    }

    // Die Drehpunkte auf dem gedachten Blatt von 200 × 200 Punkten (siehe GalgenTeil).
    private let aufhaengung = UnitPoint(x: 0.7, y: 0.075)
    private let schulter = UnitPoint(x: 0.7, y: 0.46)
    private let huefte = UnitPoint(x: 0.7, y: 0.64)

    var body: some View {
        // Die Uhr läuft nur, wenn das Spiel verloren ist. Aus ihr entstehen die Zappelbewegungen.
        TimelineView(.animation(paused: !verloren)) { uhr in
            let zeit = verloren ? uhr.date.timeIntervalSinceReferenceDate : 0
            // Jede Bewegung schwingt in ihrem eigenen Tempo, damit es nach Zappeln aussieht.
            let schwung = verloren ? sin(zeit * 7) * 5 : 0
            let armLinks = verloren ? sin(zeit * 15) * 28 : 0
            let armRechts = verloren ? sin(zeit * 17 + 2) * 28 : 0
            let beinLinks = verloren ? sin(zeit * 13 + 1) * 22 : 0
            let beinRechts = verloren ? sin(zeit * 12 + 4) * 22 : 0

            ZStack {
                // Der Galgen selbst steht fest: Boden, Pfosten, Stützen, Balken und Strebe.
                ForEach(1...6, id: \.self) { nummer in
                    teil(nummer)
                }

                // Seil und Figur pendeln gemeinsam um die Aufhängung, Arme und Beine strampeln dazu.
                ZStack {
                    teil(7)
                    teil(8)
                    teil(9)
                    teil(10).rotationEffect(.degrees(armLinks), anchor: schulter)
                    teil(11).rotationEffect(.degrees(armRechts), anchor: schulter)
                    teil(12).rotationEffect(.degrees(beinLinks), anchor: huefte)
                    teil(13).rotationEffect(.degrees(beinRechts), anchor: huefte)
                    // Das Gesicht
                    teil(14)
                    teil(15)
                    teil(16)
                }
                .rotationEffect(.degrees(schwung), anchor: aufhaengung)
            }
        }
        .animation(.easeOut(duration: 0.35), value: fehler)
        .accessibilityLabel("Galgenmännchen, \(fehler) von \(GalgenTeil.anzahl) Teilen")
    }

    /// Ein Teil der Zeichnung. Es wird sichtbar, sobald genug Fehler gemacht sind.
    /// Das Gesicht (ab Teil 14) ist feiner gezeichnet als der Rest.
    private func teil(_ nummer: Int) -> some View {
        GalgenTeil(nummer: nummer)
            .trim(from: 0, to: nummer <= fehler ? 1 : 0)
            .stroke(verloren ? Color.red : Color.primary,
                    style: StrokeStyle(lineWidth: nummer >= 14 ? 2 : 4, lineCap: .round, lineJoin: .round))
    }
}

/// Ein einzelnes Teil der Zeichnung, in dieser Reihenfolge:
/// Boden, Pfosten, zwei Stützen am Fuß, Balken, Strebe oben, Seil, Kopf, Rumpf,
/// beide Arme, beide Beine, Augen, Nase und zuletzt der Mund.
struct GalgenTeil: Shape {
    static let anzahl = 16

    let nummer: Int

    func path(in rect: CGRect) -> Path {
        // Gezeichnet wird auf einem gedachten Blatt von 200 × 200 Punkten.
        func punkt(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: rect.minX + x / 200 * rect.width, y: rect.minY + y / 200 * rect.height)
        }
        func linie(_ von: CGPoint, _ bis: CGPoint) -> Path {
            var pfad = Path()
            pfad.move(to: von)
            pfad.addLine(to: bis)
            return pfad
        }
        func kreis(_ x: Double, _ y: Double, radius: Double) -> CGRect {
            let mitte = punkt(x, y)
            let r = radius / 200 * rect.width
            return CGRect(x: mitte.x - r, y: mitte.y - r, width: r * 2, height: r * 2)
        }

        switch nummer {
        case 1: return linie(punkt(20, 190), punkt(180, 190))    // Boden
        case 2: return linie(punkt(60, 190), punkt(60, 15))      // Pfosten
        case 3: return linie(punkt(32, 190), punkt(60, 158))     // Stütze links am Fuß
        case 4: return linie(punkt(88, 190), punkt(60, 158))     // Stütze rechts am Fuß
        case 5: return linie(punkt(60, 15), punkt(140, 15))      // Balken
        case 6: return linie(punkt(60, 47), punkt(92, 15))       // Strebe zwischen Pfosten und Balken
        case 7: return linie(punkt(140, 15), punkt(140, 42))     // Seil
        case 8: return Path(ellipseIn: kreis(140, 60, radius: 18)) // Kopf
        case 9: return linie(punkt(140, 78), punkt(140, 128))    // Rumpf
        case 10: return linie(punkt(140, 92), punkt(116, 114))   // linker Arm
        case 11: return linie(punkt(140, 92), punkt(164, 114))   // rechter Arm
        case 12: return linie(punkt(140, 128), punkt(120, 168))  // linkes Bein
        case 13: return linie(punkt(140, 128), punkt(160, 168))  // rechtes Bein
        case 14:                                                 // Augen
            var augen = Path(ellipseIn: kreis(133, 56, radius: 1.5))
            augen.addEllipse(in: kreis(147, 56, radius: 1.5))
            return augen
        case 15: return linie(punkt(140, 59), punkt(140, 65))    // Nase
        default:                                                 // Mund: ein umgedrehtes U
            var mund = Path()
            mund.move(to: punkt(133, 72))
            mund.addQuadCurve(to: punkt(147, 72), control: punkt(140, 62))
            return mund
        }
    }
}

#Preview {
    let store = VokabelStore()
    GalgenSpiel(vokabeln: store.vokabeln(inKapitel: 2), richtung: .gemischt)
        .environment(store)
}
