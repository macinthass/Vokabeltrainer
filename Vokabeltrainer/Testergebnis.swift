import SwiftUI

/// Das Ergebnis eines abgeschlossenen Vokabeltests, so wie es in der Bestenliste steht.
struct Testergebnis: Codable, Identifiable {
    var id = UUID()
    var datum = Date()
    let punkte: Int
    let moeglichePunkte: Int
    let anzahlVokabeln: Int
    /// Die Kapitel, aus denen die Vokabeln des Tests stammten.
    let kapitel: [Int]
    let richtung: String
    let vorzeitigBeendet: Bool

    /// Anteil der erreichten Punkte in Prozent, gerundet.
    var prozent: Int {
        if moeglichePunkte == 0 {
            return 0
        }
        return Int((Double(punkte) / Double(moeglichePunkte) * 100).rounded())
    }

    var note: Int {
        schulnote(fuerProzent: prozent)
    }

    var kapitelText: String {
        kapitelKurztext(kapitel)
    }
}

/// Das Ergebnis einer Spielrunde für die Bestenliste.
/// Je nach Spiel sind nur manche Angaben gefüllt, die übrigen bleiben 0.
struct Spielergebnis: Codable, Identifiable {
    var id = UUID()
    var datum = Date()
    /// Der Name des Spiels, z. B. "Memory".
    let spiel: String
    let kapitel: [Int]
    let richtung: String
    /// Blitzrunde: richtige Antworten. Galgenmännchen: Wertung in Prozent.
    var punkte = 0
    /// Blitzrunde: falsche Antworten. Galgenmännchen: falsche Buchstaben.
    var fehler = 0
    /// Memory: Anzahl der Züge.
    var zuege = 0
    /// Memory: Anzahl der Paare. Galgenmännchen: Anzahl der Wörter.
    var anzahl = 0
    /// Galgenmännchen: gelöste Wörter.
    var geloest = 0
    var tipps = 0
    /// Dauer in Sekunden.
    var dauer = 0

    var kapitelText: String {
        kapitelKurztext(kapitel)
    }
}

/// Kapitel als kurzer Text: "1–6", "2" oder "1, 3, 4".
func kapitelKurztext(_ kapitel: [Int]) -> String {
    let sortiert = kapitel.sorted()
    if let erstes = sortiert.first, let letztes = sortiert.last,
       sortiert.count > 2, letztes - erstes == sortiert.count - 1 {
        return "\(erstes)–\(letztes)"
    }
    return sortiert.map { String($0) }.joined(separator: ", ")
}

/// Sekunden als "1:05".
func zeitText(_ sekunden: Int) -> String {
    "\(sekunden / 60):\(String(format: "%02d", sekunden % 60))"
}

/// Schulnote von 1 bis 6. Die Grenzen lassen sich hier leicht anpassen.
func schulnote(fuerProzent prozent: Int) -> Int {
    switch prozent {
    case 92...: return 1
    case 81...: return 2
    case 67...: return 3
    case 50...: return 4
    case 30...: return 5
    default: return 6
    }
}

func notenName(_ note: Int) -> String {
    ["sehr gut", "gut", "befriedigend", "ausreichend", "mangelhaft", "ungenügend"][note - 1]
}

/// Die Farbe einer Note: von Grün (1) über Gelb und Orange bis Rot (6).
func notenFarbe(_ note: Int) -> Color {
    switch note {
    case 1: return Color(red: 0.16, green: 0.55, blue: 0.24)
    case 2: return Color(red: 0.36, green: 0.60, blue: 0.20)
    case 3: return Color(red: 0.70, green: 0.56, blue: 0.10)
    case 4: return Color(red: 0.82, green: 0.45, blue: 0.10)
    case 5: return Color(red: 0.78, green: 0.26, blue: 0.14)
    default: return Color(red: 0.62, green: 0.14, blue: 0.11)
    }
}
