import Foundation

/// Chemicals, grouped per manufacturer. Times and capacities come from the
/// current manufacturer datasheets; anything derived rather than printed there
/// is flagged with `isEstimated: true` so the UI shows "interpolated" instead of
/// the datasheet seal.
enum ChemicalCatalog {
    static let all: [Chemical] = foma + ilford + kentmere + kodak + adox
        + rollei + compard + amaloco + moersch + washAids + wettingAgents

    /// HARMAN Selenium TDS: after the desired tone, RC 2 min / FB ≥ 30 min
    /// in fresh running water above 5 °C.
    private static let harmanSeleniumPostToningWash: [PostToningWashRule] = [
        PostToningWashRule(paperType: .resinCoated, minimumTemperatureCelsius: 5, duration: 2 * 60),
        PostToningWashRule(paperType: .fiberBased, minimumTemperatureCelsius: 5, duration: 30 * 60)
    ]

    // MARK: - Foma (dish/tray, 20 °C)
    static let foma: [Chemical] = [
        Chemical(
            id: "foma-fomatol-lqn",
            manufacturer: "Foma",
            name: "Fomatol LQN",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 100, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 70, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 35,
                            timeRange: TimeRange(minimum: 30, maximum: 45)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 25, maximum: 40)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 35,
                            timeRange: TimeRange(minimum: 15, maximum: 25)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        // Fomaspeed PAN datasheet (FOMA 10/26): Fomatol LQN 1+7, 60–90 s at 20 °C.
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-pan",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-n-chamois",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 100)
                        ),
                        // Fomatone MG Classic sheet (FOMA 04/25, CZ and EN): Fomatol LQN 1+7
                        // 1–3 min. The developers sheet (04/23) still prints 90–180 s; the
                        // newer sheet of the paper itself is followed.
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        ),
                        // List Fomapastel MG (FOMA 04/25) tiskne čas jen pro 20 °C a k němu
                        // tabulku korekcí: 18 °C × 1,3, 22 °C × 0,8, 24 °C × 0,6. Časy pro
                        // 18 / 22 / 24 °C jsou tímto násobkem dopočítané.
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 18,
                            timeRange: TimeRange(minimum: 52, maximum: 78)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 22,
                            timeRange: TimeRange(minimum: 32, maximum: 48)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 24,
                            timeRange: TimeRange(minimum: 24, maximum: 36)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-fomatol-p",
            manufacturer: "Foma",
            name: "Fomatol P",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "stock",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 100, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        )
                    ],
                    // „Vývojky pro zpracování černobílých fotopapírů“ (FOMA 04/23): jedno
                    // balení (2,5 l roztoku) zpracuje 3,75 m² barytu nebo 7,5 m² RC,
                    // tedy 1,5 / 3 m² na litr.
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-gd-l",
            manufacturer: "Foma",
            name: "GD-L",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+2",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        // FOMA GD-L sheet (04/25, CZ and EN): Fomatone MG Classic 1–3 min.
                        // The developers sheet (04/23) still prints 90–180 s; the newer
                        // sheet of the developer itself is followed, as for Fomatol LQN.
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.5),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5.0)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+3",
                    timeRules: [
                        // List Fomapastel MG (FOMA 04/25) tiskne čas jen pro 20 °C a k němu
                        // tabulku korekcí: 18 °C × 1,3, 22 °C × 0,8, 24 °C × 0,6. Časy pro
                        // 18 / 22 / 24 °C jsou tímto násobkem dopočítané.
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 18,
                            timeRange: TimeRange(minimum: 65, maximum: 104)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 50, maximum: 80)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 22,
                            timeRange: TimeRange(minimum: 40, maximum: 64)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 24,
                            timeRange: TimeRange(minimum: 30, maximum: 48)
                        )
                    ]
                    // Vydatnost list FOMA GD-L (04/25) uvádí jen pro ředění 1+2, pro 1+3
                    // žádnou – proto tu není.
                )
            ]
        ),
        Chemical(
            id: "foma-univerzalni-vyvojka",
            manufacturer: "Foma",
            name: "Univerzální vývojka",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "stock",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 100, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-fomatol-pw",
            manufacturer: "Foma",
            name: "Fomatol PW",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+0",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 180, maximum: 240)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomabrom-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 180, maximum: 240)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomaspeed-variant",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        )
                    ],
                    // „Vývojky pro zpracování černobílých fotopapírů“ (FOMA 04/23): jedno
                    // balení (1 l neředěného roztoku) zpracuje 1,5 m² papíru Fomatone MG
                    // Classic nebo Retrobrom Sp. Pro jiné papíry (Fomabrom, Fomaspeed)
                    // list vydatnost neuvádí, proto pravidla platí jen pro tyto dva.
                    capacityRules: [
                        ChemicalCapacityRule(
                            paperID: "foma-fomatone-mg-classic",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 1.5
                        ),
                        ChemicalCapacityRule(
                            paperID: "foma-retrobrom-sp",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 1.5
                        )
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+1",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 240, maximum: 360)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 300, maximum: 420)
                        )
                    ],
                    // List udává vydatnost na balení, ne na litr lázně: 1 l neředěného
                    // roztoku dá 2 l lázně 1+1, tedy 1,5 m² / 2 = 0,75 m² na litr.
                    capacityRules: [
                        ChemicalCapacityRule(
                            paperID: "foma-fomatone-mg-classic",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 0.75
                        ),
                        ChemicalCapacityRule(
                            paperID: "foma-retrobrom-sp",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 0.75
                        )
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+3",
                    timeRules: [
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 480, maximum: 720)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-retrobrom-sp",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 540, maximum: 840)
                        )
                    ],
                    // 1 l neředěného roztoku dá 4 l lázně 1+3: 1,5 m² / 4 = 0,375 m² na litr.
                    capacityRules: [
                        ChemicalCapacityRule(
                            paperID: "foma-fomatone-mg-classic",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 0.375
                        ),
                        ChemicalCapacityRule(
                            paperID: "foma-retrobrom-sp",
                            paperType: .fiberBased,
                            squareMetersPerLiter: 0.375
                        )
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-fomacitro",
            manufacturer: "Foma",
            name: "Fomacitro",
            role: .stopBath,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 10, maximum: 20)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 20, maximum: 30)
                        ),
                        // Listy těchto dvou barytových papírů (FOMA 04/25) tisknou pro
                        // Fomacitro 1+19 vlastní, kratší čas než obecných 20–30 s z listu
                        // Fomacitro: Fomatone MG Classic 10–20 s, Fomapastel MG 7–10 s.
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 10, maximum: 20)
                        ),
                        ProcessingTimeRule(
                            paperID: "foma-fomapastel-mg",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 7, maximum: 10)
                        )
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-fomafix",
            manufacturer: "Foma",
            name: "Fomafix",
            role: .fixer,
            dilutions: [
                // Ruční zpracování 1+5. List ustalovačů (FOMA 04/23) má tabulku po
                // papírech; všechny barytové v ní mají 3 min, všechny RC 1,5 min při 20 °C.
                ChemicalDilution(
                    ratio: "1+5",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 90)
                        ),
                        // List papíru Fomatone MG Classic (FOMA 04/25, česky i anglicky)
                        // uvádí pro tento barytový papír kratší čas: Fomafix 1+5 1,5 min.
                        // List ustalovačů (04/23) pro něj tiskne 3 min; řídíme se novějším
                        // listem papíru.
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 90)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0)
                    ]
                )
                // Strojní ředění 1+4 z datasheetu v katalogu není: aplikace je jen pro ruční
                // zpracování v miskách.
            ]
        ),
        Chemical(
            id: "foma-fomafix-p",
            manufacturer: "Foma",
            name: "Fomafix P",
            role: .fixer,
            dilutions: [
                // Práškový ustalovač, jen ruční zpracování. List ustalovačů (FOMA 04/23)
                // má tabulku po papírech: barytové 5 min, RC 3 min při 20 °C.
                ChemicalDilution(
                    ratio: "working solution",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 300)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        ),
                        // List papíru Fomatone MG Classic (FOMA 04/25): Fomafix P 3 min
                        // (list ustalovačů 04/23 pro něj tiskne 5 min; platí novější list).
                        ProcessingTimeRule(
                            paperID: "foma-fomatone-mg-classic",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "foma-fomatoner-sepia",
            manufacturer: "Foma",
            name: "Fomatoner Sepia",
            role: .toner,
            dilutions: [
                // Two-bath sulphide toner (bleach A + toner B), both mixed 1+9.
                // Datasheet: bleach 2–3 min at 25 °C, then an intensive wash – 3 min
                // for RC, 20–30 min for baryta papers – and only then bath B, which
                // is visual (until the darkest areas are toned) and has no printed
                // time. Final wash follows the paper's wash rules.
                // Capacity (Fomatoner Sepia sheet, FOMA 04/25): one set (2 x 250 ml of
                // concentrate = 2.5 L of each bath) tones about 5 m² → 2.0 m² per litre
                // of bath, RC and FB.
                ChemicalDilution(
                    ratio: "1+9",
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0),
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 2.0)
                    ],
                    bleach: BleachProcedure(
                        timeRules: [
                            ProcessingTimeRule(
                                paperType: .resinCoated,
                                temperatureCelsius: 25,
                                timeRange: TimeRange(minimum: 120, maximum: 180)
                            ),
                            ProcessingTimeRule(
                                paperType: .fiberBased,
                                temperatureCelsius: 25,
                                timeRange: TimeRange(minimum: 120, maximum: 180)
                            )
                        ],
                        washRules: [
                            BleachWashRule(paperType: .resinCoated, timeRange: TimeRange(seconds: 180)),
                            BleachWashRule(
                                paperType: .fiberBased,
                                timeRange: TimeRange(minimum: 20 * 60, maximum: 30 * 60)
                            )
                        ]
                    )
                )
            ]
        ),
    ]

    // MARK: - Ilford / HARMAN (dish/tray, 20 °C)
    // Capacities converted from sheets of 8×10" (0.051562 m²) to m²/L.
    // For FB paper the developers sheet ("B&W Paper Developers", July 2010) prints a
    // recommended time next to the range – MULTIGRADE 1+9 2 min (1½–3), 1+14 3 min
    // (2–5), PQ UNIVERSAL and BROMOPHEN 2 min (1½–3). That time is the default.
    static let ilford: [Chemical] = [
        Chemical(
            id: "ilford-multigrade",
            manufacturer: "Ilford",
            name: "MULTIGRADE",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "ilford-harman-direct-positive-fb",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        // MULTIGRADE RC COOLTONE. The current sheet ("MULTIGRADE RC PAPERS",
                        // Oct 2020) says all MULTIGRADE RC papers are processed the same way
                        // – that time is the default. The paper's own older sheet (June
                        // 2010) gives longer times "to obtain the coolest image colour" –
                        // that is the upper end of the range. Same for the other developers
                        // (2:00 and 3:00 for MULTIGRADE, 3:00 for PQ UNIVERSAL, 3:00–4:00
                        // for BROMOPHEN).
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 120, recommended: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5.2),
                        // „Approximately half these capacities … if only MULTIGRADE RC COOLTONE
                        // is processed“ (delší vyvolávání).
                        ChemicalCapacityRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            paperType: .resinCoated,
                            squareMetersPerLiter: 2.6
                        ),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.6)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+14",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 300, recommended: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "ilford-harman-direct-positive-fb",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 300, recommended: 180)
                        ),
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 90)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.6),
                        ChemicalCapacityRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            paperType: .resinCoated,
                            squareMetersPerLiter: 1.8
                        ),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.1)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-pq-universal",
            manufacturer: "Ilford",
            name: "PQ UNIVERSAL",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "ilford-harman-direct-positive-fb",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        // MULTIGRADE RC COOLTONE sheet (June 2010) prints 3:00 for PQ
                        // UNIVERSAL 1+9, not the full double of the normal 2:00.
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180, recommended: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.6),
                        // „Approximately half these capacities … if only MULTIGRADE RC COOLTONE
                        // is processed“ (delší vyvolávání).
                        ChemicalCapacityRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            paperType: .resinCoated,
                            squareMetersPerLiter: 1.8
                        ),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.3)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-bromophen",
            manufacturer: "Ilford",
            name: "BROMOPHEN",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+3",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240, recommended: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.6),
                        // „Approximately half these capacities … if only MULTIGRADE RC COOLTONE
                        // is processed“ (delší vyvolávání).
                        ChemicalCapacityRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            paperType: .resinCoated,
                            squareMetersPerLiter: 1.8
                        ),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.3)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-harman-warmtone",
            manufacturer: "Ilford",
            name: "HARMAN WARMTONE",
            role: .developer,
            dilutions: [
                // "HARMAN Warmtone Paper Developer" technical information (April 2015),
                // dish/tray at 20 °C: RC papers 2 min (range 1½–3), FB papers 3 min
                // (range 2½–5). One litre of concentrate at 1+9 (10 L of working
                // solution) develops "600 ... sheets (30m2) of RC paper or 350 ... sheets
                // (18m2) of FB paper" → the printed areas give 3.0 / 1.8 m² per litre.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180, recommended: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 150, maximum: 300, recommended: 180)
                        ),
                        // MULTIGRADE FB WARMTONE sheet (July 2018) prints its own, shorter
                        // time for this developer: 1:30–3:00.
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-fb-warmtone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 180)
                        ),
                        // The developer sheet excludes MULTIGRADE RC COOLTONE from the RC
                        // time ("slow to develop") and prints none for it. Estimated as
                        // double the RC time, as ILFORD advises for its other developers.
                        ProcessingTimeRule(
                            paperID: "ilford-multigrade-rc-cooltone",
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 180, maximum: 360),
                            isEstimated: true
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.8)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-ilfostop",
            manufacturer: "Ilford",
            name: "ILFOSTOP",
            role: .stopBath,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 10)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 10)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.1),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-ilfostop-pro",
            manufacturer: "Ilford",
            name: "ILFOSTOP PRO",
            role: .stopBath,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 10)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 10)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.6),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.3)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-rapid-fixer",
            manufacturer: "Ilford",
            name: "Rapid Fixer",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 30)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-hypam",
            manufacturer: "Ilford",
            name: "Hypam",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 30)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-ilfofix-ii",
            manufacturer: "Ilford",
            name: "ILFOFIX II",
            role: .fixer,
            dilutions: [
                // ILFORD "B&W Paper Developers" (July 2010) fixing table: stock, RC 2 min,
                // FB 3 min. No ILFORD sheet prints a paper capacity for ILFOFIX II, so
                // none is stored.
                ChemicalDilution(
                    ratio: "stock",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        )
                    ]
                )
            ]
        ),
        Chemical(
            id: "ilford-harman-selenium",
            manufacturer: "Ilford",
            name: "HARMAN Selenium",
            role: .toner,
            dilutions: [
                // Dish/tray, nominally 20 °C. Normal toning is visual — no printed time.
                // Capacity: at least 25 sheets of 8×10" (0.051562 m²) per litre at 1+3
                // → 1.3 m²/L, RC and FB alike.
                // After toning: RC 2 min / FB at least 30 min in running water above 5 °C.
                ChemicalDilution(
                    ratio: "1+3",
                    timeRules: [],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.3),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.3)
                    ],
                    postToningWashRules: Self.harmanSeleniumPostToningWash
                ),
                // Archival protection with minimal tone change: 2–4 minutes.
                ChemicalDilution(
                    ratio: "1+20",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        )
                    ],
                    postToningWashRules: Self.harmanSeleniumPostToningWash
                )
            ]
        ),
    ]

    // MARK: - Kentmere (dish/tray, 20 °C)
    static let kentmere: [Chemical] = [
        Chemical(
            id: "kentmere-paper-developer",
            manufacturer: "Kentmere",
            name: "Paper Developer",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        )
                    ],
                    capacityRules: [
                        // 100–150 / 75–100 sheets 8×10 per litre; the lower end is stored,
                        // as for every capacity printed as a range.
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5.2),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 3.9)
                    ]
                )
            ]
        ),
        Chemical(
            id: "kentmere-stop-bath",
            manufacturer: "Kentmere",
            name: "Stop Bath",
            role: .stopBath,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 20)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 30)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 7.7),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 7.7)
                    ]
                )
            ]
        ),
        Chemical(
            id: "kentmere-fixer",
            manufacturer: "Kentmere",
            name: "Fixer",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 300)
                        )
                    ],
                    // 60–75 RC / 30–40 FB sheets 8×10 per litre; lower end stored.
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.1),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5)
                    ]
                ),
                // "Kentmere Paper Photochemicals" (sheet code F26B, undated) prints the 1+4
                // times too: RC 1:30, FB 3:00 at 20 °C.
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        )
                    ],
                    // 75–100 RC / 30–50 FB sheets 8×10 per litre; lower end stored.
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.9),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.5)
                    ]
                )
            ]
        )
    ]

    // MARK: - Kodak (tray)
    /// KODAK Publication E103CP, "Chemicals for Black-and-White Papers" (rev. 09/18).
    static let kodak: [Chemical] = [
        Chemical(
            id: "kodak-indicator-stop-bath",
            manufacturer: "Kodak",
            name: "Indicator Stop Bath",
            role: .stopBath,
            dilutions: [
                // 1 part concentrate + 63 parts water, 10 s for RC and 15 s for
                // fiber-base papers anywhere in 18–24 °C (listed here at 20 °C).
                // The sheet prints no capacity: the bath is discarded when its
                // indicator turns purplish blue, so there is no capacity rule.
                ChemicalDilution(
                    ratio: "1+63",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 10, maximum: 10)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 15, maximum: 15)
                        )
                    ]
                )
            ]
        ),
        // DEKTOL Developer (powder, mixed to a stock solution) – tray developer.
        Chemical(
            id: "kodak-dektol",
            manufacturer: "Kodak",
            name: "Dektol",
            role: .developer,
            dilutions: [
                // Stock solution 1:2 at 20 °C: 3/4 to 3 min for RC, 3/4 to 4 min for fiber-base
                // papers. 32 sheets 8x10 in per litre = 1.6 m².
                ChemicalDilution(
                    ratio: "1+2",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 45, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 45, maximum: 240)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.6),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.6)
                    ]
                )
            ]
        ),
        // Rapid Fixer (liquid, with hardener) – for machine or tray; tray data only.
        Chemical(
            id: "kodak-rapid-fixer",
            manufacturer: "Kodak",
            name: "Rapid Fixer",
            role: .fixer,
            dilutions: [
                // Tray strength 1:7, 18–24 °C (listed at 20 °C): 2 min for RC, 5–10 min for
                // fiber-base papers in a single bath. 26 sheets 8x10 in per litre = 1.3 m².
                // The machine use at film strength is not in the catalog.
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 300, maximum: 600)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.3),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.3)
                    ]
                )
            ]
        ),
        // KODAK Fixer (powder, hardening) – tray.
        Chemical(
            id: "kodak-fixer",
            manufacturer: "Kodak",
            name: "Fixer",
            role: .fixer,
            dilutions: [
                // Powder mixed to working strength; same times and capacity as Rapid Fixer.
                ChemicalDilution(
                    ratio: "working solution",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 300, maximum: 600)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.3),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.3)
                    ]
                )
            ]
        ),
        // KODAFIX Solution (liquid, hardening) – tray.
        Chemical(
            id: "kodak-kodafix",
            manufacturer: "Kodak",
            name: "Kodafix",
            role: .fixer,
            dilutions: [
                // 1:7 is the paper strength (1:3 is for film); same times and capacity.
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 300, maximum: 600)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.3),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.3)
                    ]
                )
            ]
        )
    ]

    // MARK: - ADOX (tray, 20 °C)
    /// ADOX makes no paper in this catalog, so its developers are offered for every
    /// paper with their general RC / fiber-base times, without the datasheet seal.
    static let adox: [Chemical] = [
        // ADOX "Neutol Eco Paper Developer" technical description (17 June 2015):
        // times are ±10 s, capacity ca. 5 m²/L at 1+4 and ca. 4 m²/L at 1+9.
        Chemical(
            id: "adox-neutol-eco",
            manufacturer: "ADOX",
            name: "Neutol Eco",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 20, maximum: 40)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 60, maximum: 80)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 5)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 80)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 110)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 70, maximum: 90)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4)
                    ]
                )
            ]
        ),
        // ADOX Neutol Liquid NE (formerly Adotol Liquid NE). ADOX technical description
        // "NEUTOL LIQUID NE" (5 March 2019, linked from the German adox.de page as
        // "TA NEUTOL NE"): tray times for the normal dilution 1+7 and the economy
        // dilution 1+11, each ± 10 s, at 20 / 25 / 30 °C. The sheet prints the capacity
        // for PE/RC paper only; for baryta it says "depends on the liquid absorbed",
        // so the RC figure is used for both, as for the other ADOX developers.
        // The product texts (adox.de "1+7 to 1+15", fotoimpex) name the economy
        // dilution 1+15 with the same times; the maker's own sheet and the Agfa
        // handbook it derives from both say 1+11, and that is followed.
        Chemical(
            id: "adox-neutol-ne",
            manufacturer: "ADOX",
            name: "Neutol NE",
            role: .developer,
            dilutions: [
                // Normal dilution: PE 60 / 45 / 30 s, baryta 90 / 60 / 45 s at 20 / 25 /
                // 30 °C, each ± 10 s. 117 sheets 17.8x24 cm per litre = ca. 5 m².
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 20, maximum: 40)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 5.0)
                    ]
                ),
                // Economy dilution: PE 90 / 60 / 45 s, baryta 120 / 90 / 60 s, each
                // ± 10 s. 94 sheets 17.8x24 cm per litre = ca. 4 m². Keeps one day.
                ChemicalDilution(
                    ratio: "1+11",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 110, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4.0)
                    ]
                )
            ]
        ),
        // ADOX Neutol Liquid WA (formerly Adotol Liquid WA), warm-tone. ADOX technical
        // description "ADOTOL LIQUID WA" (3 Feb 2014): the same table as Neutol NE –
        // 1+7 and 1+11, ± 10 s, 20 / 25 / 30 °C, capacity for PE/RC paper only. The
        // sheet requires a stop bath before fixing, especially with baryta papers.
        Chemical(
            id: "adox-neutol-wa",
            manufacturer: "ADOX",
            name: "Neutol WA",
            role: .developer,
            dilutions: [
                // Normal dilution: PE 60 / 45 / 30 s, baryta 90 / 60 / 45 s at 20 / 25 /
                // 30 °C, each ± 10 s. 117 sheets 17.8x24 cm per litre = ca. 5 m².
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 20, maximum: 40)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 5.0)
                    ]
                ),
                // Economy dilution: PE 90 / 60 / 45 s, baryta 120 / 90 / 60 s, each
                // ± 10 s. 94 sheets 17.8x24 cm per litre = ca. 4 m². Keeps one day.
                ChemicalDilution(
                    ratio: "1+11",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 35, maximum: 55)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 110, maximum: 130)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 30,
                            timeRange: TimeRange(minimum: 50, maximum: 70)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4.0)
                    ]
                )
            ]
        ),
        // ADOX "MCC Developer" technical description (13 March 2015): times are ±10 s,
        // capacity ca. 8.5 m²/L at 1+4 and ca. 6.5 m²/L at 1+6.
        Chemical(
            id: "adox-mcc-developer",
            manufacturer: "ADOX",
            name: "MCC Developer",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 20, maximum: 40)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 60, maximum: 80)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 8.5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 8.5)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+6",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 65, maximum: 85)
                        ),
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 40, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 100, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 25,
                            timeRange: TimeRange(minimum: 80, maximum: 100)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 6.5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 6.5)
                    ]
                )
            ]
        ),
        // ADOX Adotol Konstant (powder, not diluted further), adox.de product page:
        // develop photo paper for about 2–4 minutes at 20 °C, up to 4 m² per litre
        // (the only figure printed, so there is no lower end to store).
        // The page gives one time for all papers, so RC and FB share it.
        Chemical(
            id: "adox-adotol-konstant",
            manufacturer: "ADOX",
            name: "Adotol Konstant",
            role: .developer,
            dilutions: [
                ChemicalDilution(
                    ratio: "working solution",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 240)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4)
                    ]
                )
            ]
        ),
        // ADOX Adofix Plus, adox.de product pages. The German page prints the paper
        // times per dilution: "Fixierzeiten PE-Papier 1+4: 30 sec." and "Baryt-Papier
        // 1+4: 60 sec." (the English page only says "fixing time for papers: 1 minute").
        // The German page names 1+7 to 1+9 as the paper dilution ("Verdünnung Papier:
        // 1+7 bis 1+9"). Capacity: 1.4–2 m² of paper per litre of working solution at
        // 1+9 (English page); none is stated per litre for 1+4 or 1+7.
        Chemical(
            id: "adox-adofix-plus",
            manufacturer: "ADOX",
            name: "Adofix Plus",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 30)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        )
                    ]
                ),
                // German page: "Fixierzeiten PE-Papier 1+7: 50 sec." and a second line,
                // also labelled "PE-Papier 1+7", with 120 sec. By its position (after
                // "Baryt-Papier 1+4") that is the fiber-base time, but the label says
                // otherwise, so the fiber-base rule is marked as an estimate.
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 50, maximum: 50)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120),
                            isEstimated: true
                        )
                    ]
                ),
                // Estimated: no page prints a time for 1+9. A weaker bath cannot fix
                // faster than 1+7, so 1+9 takes at least those times: 1 min for RC (the
                // English page's minute) and 2 min for fiber-base paper. Capacity is
                // the lower end of the 1.4–2 m² the page states for 1+9.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60),
                            isEstimated: true
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120),
                            isEstimated: true
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.4)
                    ]
                )
            ]
        ),
        // ADOX Adostab (adox.de product page): image-silver stabiliser with wetting agent,
        // used as the last bath after a thorough wash and not washed out. Dilution 1+20
        // to 1+40, 120 seconds, "2 sqm per liter of working solution (= ... per bottle
        // of 1000ml ... 40 sqm of prints)". A litre of concentrate gives 21 L at 1+20
        // (40 m² / 21 L = 1.9, the printed 2 m²) but 41 L at 1+40, where the same
        // 40 m² per bottle is 1.0 m² per litre – the lower reading is stored there.
        // No temperature is named (listed at 20 °C).
        Chemical(
            id: "adox-adostab",
            manufacturer: "ADOX",
            name: "Adostab",
            role: .stabilizer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+20",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 2.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+40",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.0)
                    ]
                )
            ]
        )
    ]

    // MARK: - Rollei (tray, 20 °C)
    /// Data sheets published by Maco Photo Products (Hans O. Mahn), the maker of the
    /// Rollei analog chemistry.
    static let rollei: [Chemical] = [
        // ROLLEI RPN Print Neutral data sheet (Maco, 2019): "equally suitable for PE/RC and
        // FB papers", one time per dilution at 20 °C, tray processing.
        Chemical(
            id: "rollei-rpn-print-neutral",
            manufacturer: "Rollei",
            name: "RPN Print Neutral",
            role: .developer,
            dilutions: [
                // Normal contrast: 2 min, 1.8 m²/L.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.8),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.8)
                    ]
                ),
                // Increased contrast: 2 min, 2.5 m²/L.
                ChemicalDilution(
                    ratio: "1+6",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 2.5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.5)
                    ]
                ),
                // Decreased contrast: 2–3 min, 1.4 m²/L.
                ChemicalDilution(
                    ratio: "1+12",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.4)
                    ]
                ),
                // Fast development: 1–1.5 min, 3.6 m²/L. The sheet also lists 1+4 for
                // processors with "individual" times; that row is not in the catalog.
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.6),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 3.6)
                    ]
                ),
                // Rapid access: 0.5–0.75 min, 5 m²/L.
                ChemicalDilution(
                    ratio: "1+2",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 45)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 45)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 5)
                    ]
                )
            ]
        ),
        // ROLLEI RCS Citro Stop data sheet (Maco, 2019): 1+19 at 20 °C, stopping time
        // 1 min for PE/RC and FB papers. No capacity is printed (indicator bath).
        Chemical(
            id: "rollei-rcs-citro-stop",
            manufacturer: "Rollei",
            name: "RCS Citro Stop",
            role: .stopBath,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        )
                    ]
                )
            ]
        ),
        // ROLLEI RXA Fix Acid data sheet (Maco, 2019): times hold for 18–40 °C (listed at
        // 20 °C), capacity in m² per litre. Can be replenished for machines; these are
        // the manual times.
        Chemical(
            id: "rollei-rxa-fix-acid",
            manufacturer: "Rollei",
            name: "RXA Fix Acid",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 5),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 3)
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 180, maximum: 240)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2)
                    ]
                )
            ]
        ),
        // ROLLEI RXN Fix Neutral data sheet (Maco, 2019), 20 °C. No capacity is printed.
        Chemical(
            id: "rollei-rxn-fix-neutral",
            manufacturer: "Rollei",
            name: "RXN Fix Neutral",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        )
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        )
                    ]
                ),
                // The sheet gives no fiber-base time at 1+9.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 180)
                        )
                    ]
                )
            ]
        )
    ]

    // MARK: - Compard (tray, 20 °C)
    /// Data sheet published by Maco Photo Products.
    static let compard: [Chemical] = [
        // COMPARD Fix Ag data sheet (Maco, 2023), 20 °C. The sheet prints a capacity of
        // 2.6 m² (RC) and 1.5 m² (fiber) without saying per how much solution, so no
        // capacity is stored.
        Chemical(
            id: "compard-fix-ag",
            manufacturer: "Compard",
            name: "Fix Ag",
            role: .fixer,
            dilutions: [
                // Rapid fixer.
                ChemicalDilution(
                    ratio: "1+5",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 180)
                        )
                    ]
                ),
                // Standard fixer.
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 180, maximum: 300)
                        )
                    ]
                )
            ]
        )
    ]

    // MARK: - Amaloco (tray)
    /// Amaloco publishes no data sheets; times are from the maker's product pages.
    static let amaloco: [Chemical] = [
        // AMALOCO AM 6006 (amaloco.com): 1+9, 1.5 min for RC and 1.5–2 min for fiber-base
        // papers. The page names no temperature; the usual 20 °C is assumed.
        Chemical(
            id: "amaloco-am-6006",
            manufacturer: "Amaloco",
            name: "AM 6006",
            role: .developer,
            dilutions: [
                // 4–5 m² per litre of working solution; the lower end is stored.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 90)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 90, maximum: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 4)
                    ]
                )
            ]
        ),
        // AMALOCO S 10 (amaloco.com): citric-acid stop bath with indicator, 0.5–1 min at
        // 1+19. No temperature is named; 20 °C is assumed.
        Chemical(
            id: "amaloco-s-10",
            manufacturer: "Amaloco",
            name: "S 10",
            role: .stopBath,
            dilutions: [
                // 1–2 m² per litre of solution; the lower end is stored.
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1)
                    ]
                )
            ]
        ),
        // AMALOCO X 55 (amaloco.com): RC paper 30 s – 1 min at 1+4, fiber-base paper
        // 4–6 min at 1+7. No temperature is named; 20 °C is assumed.
        Chemical(
            id: "amaloco-x-55",
            manufacturer: "Amaloco",
            name: "X 55",
            role: .fixer,
            dilutions: [
                // 450 sheets 18x24 cm of RC paper per litre of concentrate = 3.9 m² per
                // litre at 1+4. The page gives no fiber-base time at this dilution.
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 30, maximum: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 3.9)
                    ]
                ),
                // 320 sheets 18x24 cm of fiber-base paper per litre of concentrate = 1.7 m²
                // per litre at 1+7. The page gives no RC time at this dilution.
                ChemicalDilution(
                    ratio: "1+7",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 240, maximum: 360)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.7)
                    ]
                )
            ]
        )
    ]

    // MARK: - Moersch (tray)
    /// Moersch publishes no data sheets; times are from the maker's product pages.
    static let moersch: [Chemical] = [
        // MOERSCH SE2 Warm (moersch-photochemie.de product page).
        Chemical(
            id: "moersch-se2-warm",
            manufacturer: "Moersch",
            name: "SE2 Warm",
            role: .developer,
            dilutions: [
                // The maker's optimum: 2 min at 20 °C. 300 sheets 24x30 cm per litre of
                // concentrate = 1.4 m² per litre at 1+14.
                ChemicalDilution(
                    ratio: "1+14",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 120, maximum: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1.4),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.4)
                    ]
                ),
                // 60–75 s at 20 °C. "Diese Verdünnung wird nur empfohlen für die
                // Verarbeitung von PE-Papieren, oder auch für ungeduldige
                // Barytverarbeiter" – so the same time holds for fiber-base paper; 1+14
                // stays first and is what the maker prefers there. 2.2 m² per litre.
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 75)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 75)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 2.2),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.2)
                    ]
                )
            ]
        ),
        // MOERSCH ATS Schnellfixierbad alkalisch (moersch-photochemie.de): papers
        // 45–120 s at 1+5. No temperature is named (20 °C assumed); the "2–4 m²"
        // capacity is printed without a volume, so none is stored.
        Chemical(
            id: "moersch-ats-alkaline",
            manufacturer: "Moersch",
            name: "ATS alkaline",
            role: .fixer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+5",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 45, maximum: 120)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 45, maximum: 120)
                        )
                    ]
                )
            ]
        ),
        // MOERSCH Lobostab (moersch-photochemie.de): wetting agent with image-silver
        // stabiliser, last bath. 1+19, one minute; 500 ml of concentrate treats about
        // 20 m² of paper = 2 m² per litre of working solution.
        Chemical(
            id: "moersch-lobostab",
            manufacturer: "Moersch",
            name: "Lobostab",
            role: .stabilizer,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .resinCoated,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        ),
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 60)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 2.0),
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.0)
                    ]
                )
            ]
        )
    ]

    // MARK: - Wash aids (tray, fiber-base paper only)

    /// Wash aids go between the fixer and the wash and are for fiber-base paper only,
    /// so every time rule is a fiber-base rule. `washAid` holds what the maker says
    /// about the rinse before the bath and the wash after it; where the maker says
    /// nothing, the paper's own wash time stays.
    static let washAids: [Chemical] = [
        // ILFORD WASHAID. "ILFOSTOP, ILFOTOL, WASHAID" technical information (updated
        // Dec 2017): 1+4, FB paper 10 min, 40 sheets 8x10 in per litre = 2.1 m² (the
        // sheet prints no area for paper; its "2m2" stands in the film row); wash
        // 5 min, WASHAID 10 min, final wash 20 min, water at 18–24 °C.
        // The 5 minute final wash belongs to the optimum permanence sequence only
        // ("These sequences replace the standard fixing and washing sequence"): fixing for 1 min
        // in RAPID FIXER 1+4 (same sheet) or HYPAM 1+4 (ILFORD FB paper sheets, e.g.
        // MULTIGRADE FB WARMTONE, Jul 2018). After any other fixer bath the 20 minutes
        // apply. ILFORD gives both for its own papers, so they are applied to
        // ILFORD / HARMAN papers only.
        Chemical(
            id: "ilford-washaid",
            manufacturer: "Ilford",
            name: "WASHAID",
            role: .washAid,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 600)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 2.1)
                    ],
                    washAid: WashAidProcedure(
                        rinseBefore: 5 * 60,
                        washAfter: 20 * 60,
                        washAfterIsForOwnBrandOnly: true,
                        washAfterMinimumTemperatureCelsius: 18,
                        shortWashAfter: 5 * 60,
                        shortWashFixers: [
                            WashAidFixerCondition(fixerID: "ilford-rapid-fixer", ratio: "1+4"),
                            WashAidFixerCondition(fixerID: "ilford-hypam", ratio: "1+4")
                        ]
                    )
                )
            ]
        ),
        // KODAK PROFESSIONAL Hypo Clearing Agent (E-103CP): stock diluted 1:4, 10–30 °C,
        // 2 min single weight, 3 min double weight – every fiber-base paper in the
        // catalog is double weight. Capacity 21 sheets 8x10 in per litre without a
        // pre-rinse = 1.08 m². AJ-3: it reduces the wash to 20 minutes for double-weight
        // papers and is not recommended for RC papers.
        Chemical(
            id: "kodak-hypo-clearing-agent",
            manufacturer: "Kodak",
            name: "Hypo Clearing Agent",
            role: .washAid,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+4",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 1.08)
                    ],
                    washAid: WashAidProcedure(washAfter: 20 * 60)
                )
            ]
        ),
        // ADOX Thio-Clear Eco (adox.de product page): 1+19; rinse the fixed print
        // briefly, bathe 1–2 minutes, then wash half as long as without it.
        // 60 m² per litre of working solution. ADOX's own shop (fotoimpex.de) splits
        // the range: "Filme und PE-Papiere 1 Minute, Barytpapiere 2 Minuten" – the
        // bath is offered for fiber-base paper only, so 2 min is the default.
        Chemical(
            id: "adox-thio-clear-eco",
            manufacturer: "ADOX",
            name: "Thio-Clear Eco",
            role: .washAid,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(minimum: 60, maximum: 120, recommended: 120)
                        )
                    ],
                    capacityRules: [
                        ChemicalCapacityRule(paperType: .fiberBased, squareMetersPerLiter: 60)
                    ],
                    washAid: WashAidProcedure(washAfterFactor: 0.5)
                )
            ]
        ),
        // MOERSCH Wässerungshilfe / HCA (moersch-photochemie.de): papers 1+9 for three
        // minutes, 1+19 for five. The maker gives no shortened wash and no capacity,
        // so the paper's own wash time stays.
        Chemical(
            id: "moersch-hca",
            manufacturer: "Moersch",
            name: "HCA",
            role: .washAid,
            dilutions: [
                ChemicalDilution(
                    ratio: "1+9",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 180)
                        )
                    ]
                ),
                ChemicalDilution(
                    ratio: "1+19",
                    timeRules: [
                        ProcessingTimeRule(
                            paperType: .fiberBased,
                            temperatureCelsius: 20,
                            timeRange: TimeRange(seconds: 300)
                        )
                    ]
                )
            ]
        )
    ]

    // MARK: - Wetting agents (final rinse before drying)

    /// A wetting agent is the optional final rinse after the last wash. It is never
    /// combined with a stabiliser (see `DevelopmentSession.activeWettingAgent`).
    static let wettingAgents: [Chemical] = [
        // ILFORD ILFOTOL, Technical Information "Sundry chemicals ... ILFOSTOP, ILFOTOL,
        // WASHAID" (Dec 2017): "As a final rinse for fibre papers use ILFOTOL diluted
        // 1+200. Immerse the print complete in the rinse bath for a few seconds, the
        // time is not critical", then drain and squeegee both sides. The MULTIGRADE RC
        // papers sheet (Oct 2020) and the MULTIGRADE FB WARMTONE sheet (Jul 2018) both
        // say: "A final rinse in ILFORD ILFOTOL, diluted 1+200 with water, will aid
        // even and rapid drying."
        //
        // No figure is printed for the time, so the dilution carries no time rule: the
        // app shows "a few seconds" and the step waits for a tap instead of counting
        // down. No capacity for paper is given. Working strength keeps 7 working days.
        Chemical(
            id: "ilford-ilfotol",
            manufacturer: "Ilford",
            name: "ILFOTOL",
            role: .wettingAgent,
            dilutions: [
                ChemicalDilution(ratio: "1+200")
            ]
        )
    ]
}
