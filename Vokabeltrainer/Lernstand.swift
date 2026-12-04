import SwiftUI
import UniformTypeIdentifiers

/// Der Lernstand als kleine Datei, mit der man Fortschritte zwischen Geräten übertragen kann.
/// Gespeichert werden nur die Nummern (IDs) der gelernten Vokabeln und der Fehlerliste.
/// "nonisolated", weil die Datei beim Teilen im Hintergrund geschrieben wird.
nonisolated struct Lernstand: Codable {
    var version = 1
    var exportiertAm = Date()
    var gelernt: [Int]
    var fehler: [Int]
}

/// Verpackt den Lernstand so, dass ihn "Teilen" (AirDrop, Dateien, Mail ...) als Datei versenden kann.
struct LernstandDatei: Transferable {
    let lernstand: Lernstand

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { datei in
            let kodierer = JSONEncoder()
            kodierer.dateEncodingStrategy = .iso8601
            kodierer.outputFormatting = [.prettyPrinted, .sortedKeys]
            let daten = try kodierer.encode(datei.lernstand)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("Lernstand-ArsLatinaII.json")
            try daten.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}
