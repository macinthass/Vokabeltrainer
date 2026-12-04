import Foundation

/// Eine Vokabel, genau so aufgebaut wie ein Eintrag in vokabeln.json.
struct Vokabel: Codable, Identifiable {
    let id: Int
    let chapter: Int
    let latin: String
    let forms: String
    let isVerb: Bool
    let german: String
    let note: String

    /// Die Stammformen einzeln: "cernō, crēvī, crētus" wird zu ["cernō", "crēvī", "crētus"].
    var stammformen: [String] {
        forms.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
    }

    /// Die Nummern der Stammformen, die im Vokabeltest abgefragt werden.
    /// Kein Verb: keine. Fehlt eine Form ("—"), wird sie übersprungen.
    var abfragbareStammformen: [Int] {
        if !isVerb {
            return []
        }
        return stammformen.indices.filter { stammformen[$0] != "—" }
    }

    /// Prüft eine getippte Stammform. Nummer 0 ist das Präsens, 1 das Perfekt, 2 das PPP.
    /// Bei abgekürzten Formen wie "-uī" genügt die richtige Endung ("exercui" oder "ui").
    func istRichtigeStammform(_ antwort: String, nummer: Int) -> Bool {
        let eingabe = antwort.vereinfacht
        let loesung = stammformen[nummer]
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
            .vereinfacht

        if loesung.hasPrefix("-") {
            let endung = String(loesung.dropFirst())
            return !endung.isEmpty && eingabe.hasSuffix(endung)
        }
        return !eingabe.isEmpty && eingabe == loesung
    }

    /// Prüft eine getippte deutsche Übersetzung.
    /// Bei mehreren Bedeutungen ("denken, überlegen") reicht eine davon.
    func istRichtigeDeutscheAntwort(_ antwort: String) -> Bool {
        let eingaben = einzelneBedeutungen(aus: antwort)
        let loesungen = einzelneBedeutungen(aus: german)
        if eingaben.isEmpty {
            return false
        }
        return eingaben.allSatisfy { loesungen.contains($0) }
    }

    /// Prüft eine getippte lateinische Grundform.
    /// Aus "oculus, -ī m." wird nur "oculus" verglichen.
    func istRichtigeLateinischeAntwort(_ antwort: String) -> Bool {
        let eingabe = grundform(aus: antwort)
        return !eingabe.isEmpty && eingabe == grundform(aus: latin)
    }

    // MARK: - Kurze Fassungen für die Spiele

    /// Nur die Grundform mit Makrons: aus "oculus, -ī m." wird "oculus".
    var lateinKurz: String {
        let ersterTeil = latin.ohneKlammern.split(separator: ",").first ?? ""
        let kurz = String(ersterTeil).trimmingCharacters(in: .whitespaces)
        return kurz.isEmpty ? latin : kurz
    }

    /// Die deutschen Bedeutungen einzeln, ohne Klammerzusätze und Nummerierung.
    var deutscheBedeutungen: [String] {
        let teile = german.ohneKlammern.split(whereSeparator: { $0 == "," || $0 == ";" })
        let bedeutungen = teile
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .map { $0.replacingOccurrences(of: "^[0-9]+\\.\\s*", with: "", options: .regularExpression) }
            .filter { !$0.isEmpty }
        return bedeutungen.isEmpty ? [german] : bedeutungen
    }

    /// Alle Bedeutungen in einer Zeile: aus "das Auge (vgl. „Monokel“)" wird "das Auge".
    var deutschKurz: String {
        deutscheBedeutungen.joined(separator: ", ")
    }

    /// Eine einzelne, vollständige Bedeutung. Abgekürzte wie "weg-" werden übersprungen.
    var eineBedeutung: String {
        let ganze = deutscheBedeutungen.filter { !$0.hasPrefix("-") && !$0.hasSuffix("-") }
        return ganze.first ?? deutscheBedeutungen[0]
    }
}

/// Die Namen der Stammformen in der Reihenfolge, in der sie in der JSON-Datei stehen.
let stammformenNamen = ["Präsens", "Perfekt", "PPP"]

extension String {
    /// Entfernt Makrons und andere Zeichen über den Buchstaben und macht alles klein:
    /// "Cōgitāre" wird zu "cogitare".
    var vereinfacht: String {
        folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespaces)
    }

    /// Entfernt Zusätze in Klammern: "das Auge (vgl. „Monokel“)" wird zu "das Auge ".
    var ohneKlammern: String {
        replacingOccurrences(of: "\\([^)]*\\)", with: "", options: .regularExpression)
    }
}

/// Zerlegt "die Fähigkeit, Möglichkeit" in ["fahigkeit", "moglichkeit"].
private func einzelneBedeutungen(aus text: String) -> [String] {
    var ergebnis: [String] = []
    let teile = text.ohneKlammern.split(whereSeparator: { $0 == "," || $0 == ";" })

    for teil in teile {
        var bedeutung = String(teil).vereinfacht

        // Nummerierung wie "1. " am Anfang entfernen
        bedeutung = bedeutung.replacingOccurrences(of: "^[0-9]+\\.\\s*", with: "", options: .regularExpression)

        // Artikel am Anfang entfernen
        for artikel in ["der ", "die ", "das ", "ein ", "eine "] {
            if bedeutung.hasPrefix(artikel) {
                bedeutung = String(bedeutung.dropFirst(artikel.count))
                break
            }
        }

        if !bedeutung.isEmpty {
            ergebnis.append(bedeutung)
        }
    }
    return ergebnis
}

/// Macht aus "oculus, -ī m." die Grundform "oculus".
private func grundform(aus text: String) -> String {
    let ersterTeil = text.ohneKlammern.split(separator: ",").first ?? ""
    return String(ersterTeil).vereinfacht
}
