import Foundation
import Observation

/// Hält alle Vokabeln und den Lernstatus.
/// Die Views beobachten diesen Store und aktualisieren sich automatisch.
@Observable
class VokabelStore {
    var vokabeln: [Vokabel] = []
    var gelernteIDs: Set<Int> = []

    /// Vokabeln, die im Vokabeltest falsch beantwortet wurden (die "Fehlerliste").
    var fehlerIDs: Set<Int> = []

    /// Alle abgeschlossenen Vokabeltests für die Bestenliste, in zeitlicher Reihenfolge.
    var testergebnisse: [Testergebnis] = []

    private let speicherSchluessel = "gelernteIDs"
    private let fehlerSchluessel = "fehlerIDs"
    /// Alle beendeten Spielrunden für die Bestenliste, in zeitlicher Reihenfolge.
    var spielergebnisse: [Spielergebnis] = []

    private let ergebnisSchluessel = "testergebnisse"
    private let spielSchluessel = "spielergebnisse"

    init() {
        ladeVokabeln()
        ladeLernstatus()
    }

    // MARK: - Vokabeln

    /// Alle Kapitelnummern, die in der JSON-Datei vorkommen (1 bis 6).
    var kapitel: [Int] {
        Set(vokabeln.map { $0.chapter }).sorted()
    }

    /// Die Vokabeln eines Kapitels. Kapitel 0 bedeutet "alle Kapitel".
    func vokabeln(inKapitel kapitel: Int) -> [Vokabel] {
        if kapitel == 0 {
            return vokabeln
        }
        return vokabeln.filter { $0.chapter == kapitel }
    }

    private func ladeVokabeln() {
        guard let url = Bundle.main.url(forResource: "vokabeln", withExtension: "json") else {
            print("vokabeln.json wurde im Bundle nicht gefunden.")
            return
        }
        do {
            let daten = try Data(contentsOf: url)
            vokabeln = try JSONDecoder().decode([Vokabel].self, from: daten)
        } catch {
            print("vokabeln.json konnte nicht gelesen werden: \(error)")
        }
    }

    // MARK: - Lernstatus

    func istGelernt(_ vokabel: Vokabel) -> Bool {
        gelernteIDs.contains(vokabel.id)
    }

    /// Wer eine Vokabel als gelernt markiert, streicht sie damit auch von der Fehlerliste.
    func setze(_ vokabel: Vokabel, gelernt: Bool) {
        if gelernt {
            gelernteIDs.insert(vokabel.id)
            fehlerIDs.remove(vokabel.id)
        } else {
            gelernteIDs.remove(vokabel.id)
        }
        speichereLernstatus()
    }

    /// Nach einer falschen Antwort im Vokabeltest: unsicher und auf die Fehlerliste.
    func merkeFehler(_ vokabel: Vokabel) {
        gelernteIDs.remove(vokabel.id)
        fehlerIDs.insert(vokabel.id)
        speichereLernstatus()
    }

    /// Alle Vokabeln der Fehlerliste.
    var fehlerVokabeln: [Vokabel] {
        vokabeln.filter { fehlerIDs.contains($0.id) }
    }

    func anzahlGelernt(inKapitel kapitel: Int) -> Int {
        vokabeln(inKapitel: kapitel).filter { istGelernt($0) }.count
    }

    // MARK: - Bestenliste

    func merke(_ ergebnis: Testergebnis) {
        testergebnisse.append(ergebnis)
        speichereTestergebnisse()
    }

    func loesche(_ ergebnis: Testergebnis) {
        testergebnisse.removeAll { $0.id == ergebnis.id }
        speichereTestergebnisse()
    }

    func merke(_ ergebnis: Spielergebnis) {
        spielergebnisse.append(ergebnis)
        speichereSpielergebnisse()
    }

    func loesche(_ ergebnis: Spielergebnis) {
        spielergebnisse.removeAll { $0.id == ergebnis.id }
        speichereSpielergebnisse()
    }

    private func speichereSpielergebnisse() {
        if let daten = try? JSONEncoder().encode(spielergebnisse) {
            UserDefaults.standard.set(daten, forKey: spielSchluessel)
        }
    }

    private func speichereTestergebnisse() {
        if let daten = try? JSONEncoder().encode(testergebnisse) {
            UserDefaults.standard.set(daten, forKey: ergebnisSchluessel)
        }
    }

    // MARK: - Lernstand zwischen Geräten abgleichen

    /// Der aktuelle Lernstand als Datei zum Teilen (Export).
    var lernstandDatei: LernstandDatei {
        LernstandDatei(lernstand: Lernstand(gelernt: gelernteIDs.sorted(),
                                            fehler: fehlerIDs.sorted()))
    }

    /// Liest einen Lernstand aus einer Datei und führt ihn mit dem eigenen zusammen.
    /// Regel: Was auf einem der beiden Geräte als gelernt gilt, gilt danach auf beiden als gelernt.
    /// Die Fehlerlisten werden zusammengelegt, bereits gelernte Vokabeln fallen aus der Fehlerliste.
    /// Rückgabe: Anzahl der Vokabeln, die dadurch neu als gelernt gelten.
    func importiereLernstand(aus daten: Data) throws -> Int {
        let dekodierer = JSONDecoder()
        dekodierer.dateDecodingStrategy = .iso8601
        let fremd = try dekodierer.decode(Lernstand.self, from: daten)

        // Nur Nummern übernehmen, die es in dieser App wirklich gibt.
        let gueltig = Set(vokabeln.map { $0.id })
        let vorher = gelernteIDs.count

        gelernteIDs.formUnion(fremd.gelernt.filter { gueltig.contains($0) })
        fehlerIDs.formUnion(fremd.fehler.filter { gueltig.contains($0) })
        fehlerIDs.subtract(gelernteIDs)

        speichereLernstatus()
        return gelernteIDs.count - vorher
    }

    private func ladeLernstatus() {
        let ids = UserDefaults.standard.array(forKey: speicherSchluessel) as? [Int] ?? []
        gelernteIDs = Set(ids)

        let fehler = UserDefaults.standard.array(forKey: fehlerSchluessel) as? [Int] ?? []
        fehlerIDs = Set(fehler)

        if let daten = UserDefaults.standard.data(forKey: ergebnisSchluessel),
           let ergebnisse = try? JSONDecoder().decode([Testergebnis].self, from: daten) {
            testergebnisse = ergebnisse
        }

        if let daten = UserDefaults.standard.data(forKey: spielSchluessel),
           let ergebnisse = try? JSONDecoder().decode([Spielergebnis].self, from: daten) {
            spielergebnisse = ergebnisse
        }
    }

    private func speichereLernstatus() {
        UserDefaults.standard.set(Array(gelernteIDs), forKey: speicherSchluessel)
        UserDefaults.standard.set(Array(fehlerIDs), forKey: fehlerSchluessel)
    }
}
