import Foundation

/// Sheet sizes shared by the whole ILFORD / Kentmere catalog. Both cuts are sold and
/// each is listed in the unit its datasheet uses – inch cuts as inches, metric as cm.
enum CatalogSheetSizes {
    static let harmanSheets: [PaperSize] = [
        PaperSize.inches(width: 4, height: 5),
        PaperSize.inches(width: 5, height: 7),
        PaperSize(widthCentimeters: 13, heightCentimeters: 18),
        PaperSize(widthCentimeters: 18, heightCentimeters: 24),
        PaperSize.inches(width: 8, height: 10),
        PaperSize(widthCentimeters: 24, heightCentimeters: 30),
        PaperSize.inches(width: 11, height: 14),
        PaperSize.inches(width: 12, height: 16),
        PaperSize.inches(width: 16, height: 20)
    ]
}

/// Papers, grouped per manufacturer so a datasheet update only touches one block.
enum PaperCatalog {
    static let all: [Paper] = foma + ilford + kentmere

    static let foma: [Paper] = [
        Paper(
            id: "foma-fomabrom-variant",
            manufacturer: "Foma",
            name: "Fomabrom Variant",
            type: .fiberBased,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 35 * 60)
            ]
        ),
        Paper(
            id: "foma-fomaspeed-variant",
            manufacturer: "Foma",
            name: "Fomaspeed Variant",
            type: .resinCoated,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 4 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "foma-fomaspeed",
            manufacturer: "Foma",
            name: "Fomaspeed",
            type: .resinCoated,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 4 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 2 * 60)
            ]
        ),
        // Fomaspeed PAN datasheet (FOMA 10/26): panchromatic RC paper, surface 312,
        // grade N. Sizes as printed there (it is also sold in 39.5 mm rolls). It has
        // no safelight – infrared or complete darkness only.
        Paper(
            id: "foma-fomaspeed-pan",
            manufacturer: "Foma",
            name: "Fomaspeed PAN",
            type: .resinCoated,
            availableSizes: [
                PaperSize(widthCentimeters: 9.96, heightCentimeters: 12.5),
                PaperSize(widthCentimeters: 12.7, heightCentimeters: 17.8),
                PaperSize(widthCentimeters: 20.3, heightCentimeters: 25.4),
                PaperSize(widthCentimeters: 30.5, heightCentimeters: 40.6)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 4 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "foma-fomabrom",
            manufacturer: "Foma",
            name: "Fomabrom",
            type: .fiberBased,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 30 * 60)
            ]
        ),
        Paper(
            id: "foma-fomabrom-n-chamois",
            manufacturer: "Foma",
            name: "Fomabrom N chamois",
            type: .fiberBased,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 30 * 60)
            ]
        ),
        Paper(
            id: "foma-fomatone-mg-classic",
            manufacturer: "Foma",
            name: "Fomatone MG Classic",
            type: .fiberBased,
            availableSizes: [
                PaperSize(widthCentimeters: 9, heightCentimeters: 13),
                PaperSize(widthCentimeters: 10, heightCentimeters: 15),
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 30 * 60)
            ]
        ),
        Paper(
            id: "foma-retrobrom-sp",
            manufacturer: "Foma",
            name: "Retrobrom Sp",
            type: .fiberBased,
            availableSizes: [
                PaperSize(widthCentimeters: 13, heightCentimeters: 18),
                PaperSize(widthCentimeters: 18, heightCentimeters: 24),
                PaperSize(widthCentimeters: 24, heightCentimeters: 30),
                PaperSize(widthCentimeters: 30, heightCentimeters: 40),
                PaperSize(widthCentimeters: 40, heightCentimeters: 50),
                PaperSize(widthCentimeters: 50, heightCentimeters: 60)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 30 * 60)
            ]
        ),
        Paper(
            id: "foma-fomapastel-mg",
            manufacturer: "Foma",
            name: "Fomapastel MG",
            type: .fiberBased,
            // Foma lists this one in inch cuts, unlike the rest of its range.
            availableSizes: [
                PaperSize.inches(width: 8, height: 10),
                PaperSize.inches(width: 12, height: 16),
                PaperSize.inches(width: 20, height: 24)
            ],
            washRules: [
                WashRule(maximumTemperatureCelsius: 12, duration: 45 * 60),
                WashRule(minimumTemperatureCelsius: 12, duration: 35 * 60)
            ]
        )
    ]

    static let ilford: [Paper] = [
        Paper(
            id: "ilford-harman-direct-positive-fb",
            manufacturer: "Ilford",
            name: "HARMAN Direct Positive FB",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-deluxe",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Deluxe",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-portfolio",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Portfolio",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-warmtone",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Warmtone",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-cooltone",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Cooltone",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-classic",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Classic",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 45 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-cooltone",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Cooltone",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-warmtone",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Warmtone",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-art-300",
            manufacturer: "Ilford",
            name: "MULTIGRADE ART 300",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 45 * 60)
            ]
        )
    ]

    static let kentmere: [Paper] = [
        Paper(
            id: "kentmere-vc-select",
            manufacturer: "Kentmere",
            name: "VC Select",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.harmanSheets,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        )
    ]
}
