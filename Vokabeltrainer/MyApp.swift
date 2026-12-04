import SwiftUI

@main struct MyApp: App {
    @State private var store = VokabelStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
        // Die Größe eines neuen Fensters. Bei Bedarf wächst es später von selbst (siehe Fenster.swift).
        .defaultSize(width: 1000, height: 720)
        #if os(macOS)
        .commands {
            // Ersetzt den Menüpunkt "Über …" durch unsere erweiterte Fassung.
            CommandGroup(replacing: .appInfo) {
                Button("Über Ars Latina II Wortkunde") {
                    zeigeUeberFenster(store: store)
                }
            }
        }
        #endif
    }
}
