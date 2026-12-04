#if os(macOS)
import AppKit

/// Zeigt das normale "Über"-Fenster von macOS mit ein paar zusätzlichen Zeilen.
/// Symbol, Name, Version und Copyright ergänzt macOS selbst.
func zeigeUeberFenster(store: VokabelStore) {
    let anzahlVokabeln = store.vokabeln.count
    let anzahlVerben = store.vokabeln.filter { $0.isVerb }.count

    let text = """
    Quelle: Ars Latina 2 (Schöningh), Wortkunde S. 85–89, Kapitel 1–6
    \(anzahlVokabeln) Vokabeln, davon \(anzahlVerben) Verben
    Lernstand: \(store.gelernteIDs.count) von \(anzahlVokabeln) gelernt

    Private Lernhilfe, nicht vom Verlag
    """

    let zentriert = NSMutableParagraphStyle()
    zentriert.alignment = .center

    let zeilen = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
        .foregroundColor: NSColor.labelColor,
        .paragraphStyle: zentriert,
    ])

    NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: zeilen])
    NSApplication.shared.activate()
}
#endif
