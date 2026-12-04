import SwiftUI

/// Schalter für "Alle Kapitel" und für jedes einzelne Kapitel.
/// Wird in den Einstellungen von Vokabeltest und Spielen verwendet.
struct KapitelSchalter: View {
    /// Die Kapitel, die zur Auswahl stehen.
    let kapitel: [Int]
    @Binding var gewaehlt: Set<Int>

    var body: some View {
        Toggle("Alle Kapitel", isOn: Binding(
            get: { gewaehlt.isSuperset(of: kapitel) },
            set: { alle in
                gewaehlt = alle ? Set(kapitel) : []
            }
        ))
        ForEach(kapitel, id: \.self) { nummer in
            Toggle("Kapitel \(nummer)", isOn: Binding(
                get: { gewaehlt.contains(nummer) },
                set: { an in
                    if an {
                        gewaehlt.insert(nummer)
                    } else {
                        gewaehlt.remove(nummer)
                    }
                }
            ))
        }
    }
}
