import SwiftUI
#if os(macOS)
import AppKit
#endif

extension View {
    /// Auf dem Mac: vergrößert das Fenster, falls es kleiner ist als angegeben.
    /// Verkleinert wird nie, und größer als der Bildschirm wird es auch nicht.
    /// Auf iPhone und iPad passiert nichts.
    func fensterMindestens(breite: CGFloat, hoehe: CGFloat) -> some View {
        #if os(macOS)
        modifier(FensterMindestgroesse(breite: breite, hoehe: hoehe))
        #else
        self
        #endif
    }
}

#if os(macOS)
private struct FensterMindestgroesse: ViewModifier {
    let breite: CGFloat
    let hoehe: CGFloat

    func body(content: Content) -> some View {
        content
            .onAppear {
                passeFensterAn()
            }
            // Ändert sich der Platzbedarf (z. B. am Spielende), wird noch einmal angepasst.
            .onChange(of: hoehe) {
                passeFensterAn()
            }
            .onChange(of: breite) {
                passeFensterAn()
            }
    }

    private func passeFensterAn() {
        guard let fenster = NSApp.keyWindow ?? NSApp.mainWindow,
              let schirm = fenster.screen,
              !fenster.styleMask.contains(.fullScreen) else {
            return
        }
        let platz = schirm.visibleFrame
        var rahmen = fenster.frame

        let neueBreite = min(max(rahmen.width, breite), platz.width)
        let neueHoehe = min(max(rahmen.height, hoehe), platz.height)
        if neueBreite == rahmen.width && neueHoehe == rahmen.height {
            return
        }

        // Die obere linke Ecke bleibt, wo sie ist. Das Fenster wächst nach rechts und unten,
        // rutscht aber so weit zurück, dass es ganz auf dem Bildschirm bleibt.
        let oben = rahmen.maxY
        rahmen.size = CGSize(width: neueBreite, height: neueHoehe)
        rahmen.origin.y = max(oben - neueHoehe, platz.minY)
        rahmen.origin.x = max(min(rahmen.origin.x, platz.maxX - neueBreite), platz.minX)

        fenster.setFrame(rahmen, display: true, animate: true)
    }
}
#endif
