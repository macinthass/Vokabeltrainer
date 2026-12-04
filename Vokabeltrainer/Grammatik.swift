import Foundation

// MARK: - Aufbau

/// Eine Formentabelle, z. B. "Präsens" mit den Spalten Aktiv und Passiv.
struct Tafel: Identifiable {
    let id: String
    let titel: String
    /// Die Überschriften der Spalten, z. B. ["Singular", "Plural"].
    let spalten: [String]
    /// Die Beschriftungen der Zeilen, z. B. die Fälle oder die Personen.
    let zeilen: [String]
    /// Die Formen: erst die Zeile, dann die Spalte. "—" heißt: Diese Form gibt es nicht.
    /// Mehrere richtige Formen sind mit " / " getrennt.
    let formen: [[String]]
}

/// Ein Thema zum Lernen, z. B. die a-Deklination am Beispiel "domina".
struct Thema: Identifiable {
    let id: String
    let titel: String
    /// Das Beispielwort, an dem die Formen gezeigt werden.
    let lemma: String
    /// Das Beispielwort mit Übersetzung.
    let beispiel: String
    let tafeln: [Tafel]

    /// Alle Formen der angegebenen Tabellen als einzelne Fragen.
    func fragen(aus tafeln: [Tafel]) -> [Formfrage] {
        var ergebnis: [Formfrage] = []
        for tafel in tafeln {
            for (z, zeile) in tafel.zeilen.enumerated() {
                for (s, spalte) in tafel.spalten.enumerated() where tafel.formen[z][s] != "—" {
                    // Der Tabellentitel steht nur dabei, wenn das Thema mehrere Tabellen hat.
                    let teile = [self.tafeln.count > 1 ? tafel.titel : "", zeile, spalte].filter { !$0.isEmpty }
                    ergebnis.append(Formfrage(lemma: lemma,
                                              beschreibung: teile.joined(separator: " · "),
                                              loesung: tafel.formen[z][s]))
                }
            }
        }
        return ergebnis
    }
}

/// Eine einzelne abgefragte Form, z. B. "domina · Akkusativ · Plural".
struct Formfrage: Identifiable {
    let id = UUID()
    let lemma: String
    let beschreibung: String
    let loesung: String
}

/// Die drei Bereiche der Grammatik in der Seitenleiste.
enum Grammatikbereich: String, CaseIterable, Hashable {
    case deklinationen = "Deklinationen"
    case konjugationen = "Konjugationen"
    case pronomen = "Pronomen"

    var themen: [Thema] {
        switch self {
        case .deklinationen: return deklinationsThemen
        case .konjugationen: return konjugationsThemen
        case .pronomen: return pronomenThemen
        }
    }
}

/// Prüft eine getippte Form. Makrons und Großschreibung sind egal.
/// Gibt es mehrere richtige Formen ("iī / eī"), reicht eine davon.
func formIstRichtig(_ antwort: String, loesung: String) -> Bool {
    func vereinfache(_ text: String) -> String {
        text.split(separator: " ").joined(separator: " ").vereinfacht
    }
    let eingabe = vereinfache(antwort)
    if eingabe.isEmpty {
        return false
    }
    let richtige = loesung.split(separator: "/").map { vereinfache(String($0)) }
    return richtige.contains(eingabe) || eingabe == vereinfache(loesung)
}

// MARK: - Hilfen zum Aufschreiben der Tabellen

private let faelle = ["Nominativ", "Genitiv", "Dativ", "Akkusativ", "Ablativ"]
private let personen = ["1. Sg.", "2. Sg.", "3. Sg.", "1. Pl.", "2. Pl.", "3. Pl."]

/// Zerlegt "iī/eī eae ea" in ["iī / eī", "eae", "ea"].
private func woerter(_ text: String) -> [String] {
    text.split(separator: " ").map { $0.replacingOccurrences(of: "/", with: " / ") }
}

/// Ein Nomen mit seinen fünf Fällen im Singular und Plural.
private func nomen(_ titel: String, _ lemma: String, _ beispiel: String, sg: String, pl: String) -> Thema {
    let singular = woerter(sg)
    let plural = woerter(pl)
    let tafel = Tafel(id: lemma, titel: titel, spalten: ["Singular", "Plural"], zeilen: faelle,
                      formen: faelle.indices.map { [singular[$0], plural[$0]] })
    return Thema(id: lemma, titel: titel, lemma: lemma, beispiel: beispiel, tafeln: [tafel])
}

/// Ein Pronomen mit drei Geschlechtern. Die Fälle sind mit "|" getrennt.
private func pronomen(_ titel: String, _ lemma: String, _ beispiel: String, sg: String, pl: String) -> Thema {
    func tafel(_ name: String, _ text: String) -> Tafel {
        Tafel(id: "\(lemma)-\(name)", titel: name, spalten: ["m.", "f.", "n."], zeilen: faelle,
              formen: text.split(separator: "|").map { woerter(String($0)) })
    }
    return Thema(id: lemma, titel: titel, lemma: lemma, beispiel: beispiel,
                 tafeln: [tafel("Singular", sg), tafel("Plural", pl)])
}

// MARK: - Deklinationen

let deklinationsThemen: [Thema] = [
    nomen("a-Deklination", "domina", "domina, -ae f. – die Herrin",
          sg: "domina dominae dominae dominam dominā",
          pl: "dominae dominārum dominīs dominās dominīs"),
    nomen("o-Deklination (maskulin)", "dominus", "dominus, -ī m. – der Herr",
          sg: "dominus dominī dominō dominum dominō",
          pl: "dominī dominōrum dominīs dominōs dominīs"),
    nomen("o-Deklination (neutrum)", "templum", "templum, -ī n. – der Tempel",
          sg: "templum templī templō templum templō",
          pl: "templa templōrum templīs templa templīs"),
    nomen("3. Deklination: Konsonantenstämme", "rēx", "rēx, rēgis m. – der König",
          sg: "rēx rēgis rēgī rēgem rēge",
          pl: "rēgēs rēgum rēgibus rēgēs rēgibus"),
    nomen("3. Deklination: Konsonantenstämme (neutrum)", "corpus", "corpus, corporis n. – der Körper",
          sg: "corpus corporis corporī corpus corpore",
          pl: "corpora corporum corporibus corpora corporibus"),
    nomen("3. Deklination: gemischte Stämme", "nāvis", "nāvis, -is f. – das Schiff",
          sg: "nāvis nāvis nāvī nāvem nāve",
          pl: "nāvēs nāvium nāvibus nāvēs nāvibus"),
    nomen("3. Deklination: i-Stämme (neutrum)", "mare", "mare, -is n. – das Meer",
          sg: "mare maris marī mare marī",
          pl: "maria marium maribus maria maribus"),
    nomen("u-Deklination", "exercitus", "exercitus, -ūs m. – das Heer",
          sg: "exercitus exercitūs exercituī exercitum exercitū",
          pl: "exercitūs exercituum exercitibus exercitūs exercitibus"),
    nomen("u-Deklination (neutrum)", "cornū", "cornū, -ūs n. – das Horn",
          sg: "cornū cornūs cornū cornū cornū",
          pl: "cornua cornuum cornibus cornua cornibus"),
    nomen("e-Deklination", "rēs", "rēs, reī f. – die Sache",
          sg: "rēs reī reī rem rē",
          pl: "rēs rērum rēbus rēs rēbus"),
]

// MARK: - Pronomen

let pronomenThemen: [Thema] = [
    pronomen("hic, haec, hoc", "hic", "hic, haec, hoc – dieser (hier)",
             sg: "hic haec hoc | huius huius huius | huic huic huic | hunc hanc hoc | hōc hāc hōc",
             pl: "hī hae haec | hōrum hārum hōrum | hīs hīs hīs | hōs hās haec | hīs hīs hīs"),
    pronomen("ille, illa, illud", "ille", "ille, illa, illud – jener",
             sg: "ille illa illud | illīus illīus illīus | illī illī illī | illum illam illud | illō illā illō",
             pl: "illī illae illa | illōrum illārum illōrum | illīs illīs illīs | illōs illās illa | illīs illīs illīs"),
    pronomen("is, ea, id", "is", "is, ea, id – dieser, er",
             sg: "is ea id | eius eius eius | eī eī eī | eum eam id | eō eā eō",
             pl: "iī/eī eae ea | eōrum eārum eōrum | iīs/eīs iīs/eīs iīs/eīs | eōs eās ea | iīs/eīs iīs/eīs iīs/eīs"),
    pronomen("iste, ista, istud", "iste", "iste, ista, istud – dieser da",
             sg: "iste ista istud | istīus istīus istīus | istī istī istī | istum istam istud | istō istā istō",
             pl: "istī istae ista | istōrum istārum istōrum | istīs istīs istīs | istōs istās ista | istīs istīs istīs"),
    pronomen("ipse, ipsa, ipsum", "ipse", "ipse, ipsa, ipsum – selbst",
             sg: "ipse ipsa ipsum | ipsīus ipsīus ipsīus | ipsī ipsī ipsī | ipsum ipsam ipsum | ipsō ipsā ipsō",
             pl: "ipsī ipsae ipsa | ipsōrum ipsārum ipsōrum | ipsīs ipsīs ipsīs | ipsōs ipsās ipsa | ipsīs ipsīs ipsīs"),
    pronomen("īdem, eadem, idem", "īdem", "īdem, eadem, idem – derselbe",
             sg: "īdem eadem idem | eiusdem eiusdem eiusdem | eīdem eīdem eīdem | eundem eandem idem | eōdem eādem eōdem",
             pl: "īdem/eīdem eaedem eadem | eōrundem eārundem eōrundem | īsdem/eīsdem īsdem/eīsdem īsdem/eīsdem | eōsdem eāsdem eadem | īsdem/eīsdem īsdem/eīsdem īsdem/eīsdem"),
    pronomen("quī, quae, quod", "quī", "quī, quae, quod – der, welcher (Relativpronomen)",
             sg: "quī quae quod | cuius cuius cuius | cui cui cui | quem quam quod | quō quā quō",
             pl: "quī quae quae | quōrum quārum quōrum | quibus quibus quibus | quōs quās quae | quibus quibus quibus"),
    Thema(id: "ego", titel: "Personalpronomen", lemma: "Personalpronomen",
          beispiel: "ego, tū, nōs, vōs und das Reflexivpronomen sē",
          tafeln: [Tafel(id: "ego", titel: "Personalpronomen",
                         spalten: ["ich", "du", "wir", "ihr", "sich"], zeilen: faelle,
                         formen: ["ego tū nōs vōs —",
                                  "meī tuī nostrī/nostrum vestrī/vestrum suī",
                                  "mihi tibi nōbīs vōbīs sibi",
                                  "mē tē nōs vōs sē",
                                  "mē tē nōbīs vōbīs sē"].map { woerter($0) })]),
]

// MARK: - Konjugationen

/// Die Formen von "esse", aus denen auch das Passiv des Perfekts gebildet wird.
private let sumPraesens = ["sum", "es", "est", "sumus", "estis", "sunt"]
private let sumImperfekt = ["eram", "erās", "erat", "erāmus", "erātis", "erant"]
private let sumFutur = ["erō", "eris", "erit", "erimus", "eritis", "erunt"]
private let sumKonjPraesens = ["sim", "sīs", "sit", "sīmus", "sītis", "sint"]
private let sumKonjImperfekt = ["essem", "essēs", "esset", "essēmus", "essētis", "essent"]

// Die Endungen, die an den Perfektstamm treten (bei allen Verben gleich).
private let perfektEndungen = ["ī", "istī", "it", "imus", "istis", "ērunt"]
private let futurIIEndungen = ["erō", "eris", "erit", "erimus", "eritis", "erint"]
private let konjPerfektEndungen = ["erim", "eris", "erit", "erimus", "eritis", "erint"]
private let konjPlusquamEndungen = ["issem", "issēs", "isset", "issēmus", "issētis", "issent"]

/// Ein Musterverb mit allem, was man braucht, um seine Formen zu bilden.
private struct Verbmuster {
    let titel: String
    let infinitiv: String
    let deutsch: String
    let praesensAktiv: String
    let praesensPassiv: String
    /// "laudā" in laudā-bam
    let imperfektStamm: String
    /// "laudā" in laudā-bō oder "reg" in reg-am
    let futurStamm: String
    /// true: Futur mit -bō, -bis (ā- und ē-Konjugation). false: mit -am, -ēs.
    let futurMitB: Bool
    /// "laud" in laud-em oder "mone" in mone-am
    let konjunktivStamm: String
    /// true: Konjunktiv Präsens mit e (ā-Konjugation). false: mit a.
    let konjunktivMitE: Bool
    /// "laudā" in laudā-rem
    let konjImperfektStamm: String
    /// "laudāv" in laudāv-ī
    let perfektStamm: String
    /// "laudāt" in laudāt-us
    let pppStamm: String
    /// Singular und Plural, z. B. "laudā laudāte"
    let imperativ: String
    /// Infinitiv Präsens Passiv, z. B. "laudārī"
    let infinitivPassiv: String
}

private func verb(_ m: Verbmuster) -> Thema {
    /// Hängt an einen Stamm sechs Endungen.
    func mit(_ stamm: String, _ endungen: [String]) -> [String] {
        endungen.map { stamm + $0 }
    }
    /// Das Passiv der Perfektzeiten: Partizip und eine Form von "esse".
    func partizipMit(_ formenVonEsse: [String]) -> [String] {
        formenVonEsse.enumerated().map { m.pppStamm + ($0.offset < 3 ? "us " : "ī ") + $0.element }
    }
    /// Eine Zeit, die es nur im Indikativ gibt (Futur I und II): Aktiv und Passiv nebeneinander.
    func tafel(_ titel: String, _ aktiv: [String], _ passiv: [String]) -> Tafel {
        Tafel(id: "\(m.infinitiv)-\(titel)", titel: titel, spalten: ["Aktiv", "Passiv"], zeilen: personen,
              formen: personen.indices.map { [aktiv[$0], passiv[$0]] })
    }
    /// Eine Zeit mit Indikativ und Konjunktiv: alle vier Reihen nebeneinander.
    func tafel(_ titel: String, aktiv: [String], aktivKonj: [String], passiv: [String], passivKonj: [String]) -> Tafel {
        Tafel(id: "\(m.infinitiv)-\(titel)", titel: titel,
              spalten: ["Indikativ Aktiv", "Konjunktiv Aktiv", "Indikativ Passiv", "Konjunktiv Passiv"], zeilen: personen,
              formen: personen.indices.map { [aktiv[$0], aktivKonj[$0], passiv[$0], passivKonj[$0]] })
    }

    let futurAktiv = m.futurMitB ? ["bō", "bis", "bit", "bimus", "bitis", "bunt"]
                                 : ["am", "ēs", "et", "ēmus", "ētis", "ent"]
    let futurPassiv = m.futurMitB ? ["bor", "beris", "bitur", "bimur", "biminī", "buntur"]
                                  : ["ar", "ēris", "ētur", "ēmur", "ēminī", "entur"]
    let konjAktiv = m.konjunktivMitE ? ["em", "ēs", "et", "ēmus", "ētis", "ent"]
                                     : ["am", "ās", "at", "āmus", "ātis", "ant"]
    let konjPassiv = m.konjunktivMitE ? ["er", "ēris", "ētur", "ēmur", "ēminī", "entur"]
                                      : ["ar", "āris", "ātur", "āmur", "āminī", "antur"]

    let tafeln = [
        tafel("Präsens",
              aktiv: woerter(m.praesensAktiv), aktivKonj: mit(m.konjunktivStamm, konjAktiv),
              passiv: woerter(m.praesensPassiv), passivKonj: mit(m.konjunktivStamm, konjPassiv)),
        tafel("Imperfekt",
              aktiv: mit(m.imperfektStamm, ["bam", "bās", "bat", "bāmus", "bātis", "bant"]),
              aktivKonj: mit(m.konjImperfektStamm, ["rem", "rēs", "ret", "rēmus", "rētis", "rent"]),
              passiv: mit(m.imperfektStamm, ["bar", "bāris", "bātur", "bāmur", "bāminī", "bantur"]),
              passivKonj: mit(m.konjImperfektStamm, ["rer", "rēris", "rētur", "rēmur", "rēminī", "rentur"])),
        tafel("Futur I", mit(m.futurStamm, futurAktiv), mit(m.futurStamm, futurPassiv)),
        tafel("Perfekt",
              aktiv: mit(m.perfektStamm, perfektEndungen), aktivKonj: mit(m.perfektStamm, konjPerfektEndungen),
              passiv: partizipMit(sumPraesens), passivKonj: partizipMit(sumKonjPraesens)),
        tafel("Plusquamperfekt",
              aktiv: mit(m.perfektStamm, sumImperfekt), aktivKonj: mit(m.perfektStamm, konjPlusquamEndungen),
              passiv: partizipMit(sumImperfekt), passivKonj: partizipMit(sumKonjImperfekt)),
        tafel("Futur II", mit(m.perfektStamm, futurIIEndungen), partizipMit(sumFutur)),
        Tafel(id: "\(m.infinitiv)-Imperativ", titel: "Imperativ", spalten: ["Aktiv"], zeilen: ["Singular", "Plural"],
              formen: woerter(m.imperativ).map { [$0] }),
        Tafel(id: "\(m.infinitiv)-Infinitive", titel: "Infinitive", spalten: ["Aktiv", "Passiv"],
              zeilen: ["Präsens", "Perfekt", "Futur"],
              formen: [[m.infinitiv, m.infinitivPassiv],
                       [m.perfektStamm + "isse", m.pppStamm + "um esse"],
                       [m.pppStamm + "ūrum esse", m.pppStamm + "um īrī"]]),
    ]
    return Thema(id: m.infinitiv, titel: m.titel, lemma: m.infinitiv,
                 beispiel: "\(m.infinitiv) – \(m.deutsch)", tafeln: tafeln)
}

/// "esse" hat kein Passiv, deshalb stehen hier nur Indikativ und Konjunktiv nebeneinander.
private let esseThema: Thema = {
    /// Eine Zeit, die es nur im Indikativ gibt (Futur I und II).
    func tafel(_ titel: String, _ formen: [String]) -> Tafel {
        Tafel(id: "esse-\(titel)", titel: titel, spalten: [""], zeilen: personen, formen: formen.map { [$0] })
    }
    /// Eine Zeit mit Indikativ und Konjunktiv nebeneinander.
    func tafel(_ titel: String, _ indikativ: [String], _ konjunktiv: [String]) -> Tafel {
        Tafel(id: "esse-\(titel)", titel: titel, spalten: ["Indikativ", "Konjunktiv"], zeilen: personen,
              formen: personen.indices.map { [indikativ[$0], konjunktiv[$0]] })
    }
    func mit(_ endungen: [String]) -> [String] {
        endungen.map { "fu" + $0 }
    }
    return Thema(id: "esse", titel: "esse", lemma: "esse", beispiel: "esse – sein", tafeln: [
        tafel("Präsens", sumPraesens, sumKonjPraesens),
        tafel("Imperfekt", sumImperfekt, sumKonjImperfekt),
        tafel("Futur I", sumFutur),
        tafel("Perfekt", mit(perfektEndungen), mit(konjPerfektEndungen)),
        tafel("Plusquamperfekt", mit(sumImperfekt), mit(konjPlusquamEndungen)),
        tafel("Futur II", mit(futurIIEndungen)),
        Tafel(id: "esse-Imperativ", titel: "Imperativ", spalten: [""], zeilen: ["Singular", "Plural"],
              formen: [["es"], ["este"]]),
        Tafel(id: "esse-Infinitive", titel: "Infinitive", spalten: [""], zeilen: ["Präsens", "Perfekt", "Futur"],
              formen: [["esse"], ["fuisse"], ["futūrum esse / fore"]]),
    ])
}()

let konjugationsThemen: [Thema] = [
    verb(Verbmuster(titel: "ā-Konjugation", infinitiv: "laudāre", deutsch: "loben",
                    praesensAktiv: "laudō laudās laudat laudāmus laudātis laudant",
                    praesensPassiv: "laudor laudāris laudātur laudāmur laudāminī laudantur",
                    imperfektStamm: "laudā", futurStamm: "laudā", futurMitB: true,
                    konjunktivStamm: "laud", konjunktivMitE: true, konjImperfektStamm: "laudā",
                    perfektStamm: "laudāv", pppStamm: "laudāt",
                    imperativ: "laudā laudāte", infinitivPassiv: "laudārī")),
    verb(Verbmuster(titel: "ē-Konjugation", infinitiv: "monēre", deutsch: "mahnen",
                    praesensAktiv: "moneō monēs monet monēmus monētis monent",
                    praesensPassiv: "moneor monēris monētur monēmur monēminī monentur",
                    imperfektStamm: "monē", futurStamm: "monē", futurMitB: true,
                    konjunktivStamm: "mone", konjunktivMitE: false, konjImperfektStamm: "monē",
                    perfektStamm: "monu", pppStamm: "monit",
                    imperativ: "monē monēte", infinitivPassiv: "monērī")),
    verb(Verbmuster(titel: "ī-Konjugation", infinitiv: "audīre", deutsch: "hören",
                    praesensAktiv: "audiō audīs audit audīmus audītis audiunt",
                    praesensPassiv: "audior audīris audītur audīmur audīminī audiuntur",
                    imperfektStamm: "audiē", futurStamm: "audi", futurMitB: false,
                    konjunktivStamm: "audi", konjunktivMitE: false, konjImperfektStamm: "audī",
                    perfektStamm: "audīv", pppStamm: "audīt",
                    imperativ: "audī audīte", infinitivPassiv: "audīrī")),
    verb(Verbmuster(titel: "Konsonantische Konjugation", infinitiv: "regere", deutsch: "lenken, leiten",
                    praesensAktiv: "regō regis regit regimus regitis regunt",
                    praesensPassiv: "regor regeris regitur regimur regiminī reguntur",
                    imperfektStamm: "regē", futurStamm: "reg", futurMitB: false,
                    konjunktivStamm: "reg", konjunktivMitE: false, konjImperfektStamm: "rege",
                    perfektStamm: "rēx", pppStamm: "rēct",
                    imperativ: "rege regite", infinitivPassiv: "regī")),
    verb(Verbmuster(titel: "Konsonantische Konjugation mit i-Erweiterung", infinitiv: "capere", deutsch: "fangen, fassen",
                    praesensAktiv: "capiō capis capit capimus capitis capiunt",
                    praesensPassiv: "capior caperis capitur capimur capiminī capiuntur",
                    imperfektStamm: "capiē", futurStamm: "capi", futurMitB: false,
                    konjunktivStamm: "capi", konjunktivMitE: false, konjImperfektStamm: "cape",
                    perfektStamm: "cēp", pppStamm: "capt",
                    imperativ: "cape capite", infinitivPassiv: "capī")),
    esseThema,
]
