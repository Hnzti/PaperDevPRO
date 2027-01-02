import Foundation

/// Sheet sizes of the ILFORD / HARMAN / Kentmere papers, per paper.
///
/// No ILFORD technical sheet prints sizes; the source is ILFORD's "Product
/// availability list" ("Updated March 2024"), stock sheet items only – rolls and
/// non-stock items are left out, surfaces of one paper are merged. Inch cuts
/// (12.7x17.8 cm = 5x7 in, 20.3x25.4 cm = 8x10 in …) are stored as inches so their
/// dimensions are exact; 10x15, 10.5x14.8, 17.8x24, 21x29.7 and 24x30.5 cm are
/// metric cuts.
enum CatalogSheetSizes {
    private static func inch(_ width: Double, _ height: Double) -> PaperSize {
        PaperSize.inches(width: width, height: height)
    }

    private static func cm(_ width: Double, _ height: Double) -> PaperSize {
        PaperSize(widthCentimeters: width, heightCentimeters: height)
    }

    /// MULTIGRADE FB Classic, FB Cooltone, FB Warmtone and ART 300 share one range.
    static let ilfordFiberBase: [PaperSize] = [
        inch(5, 7), cm(17.8, 24), inch(8, 10), cm(24, 30.5),
        inch(11, 14), inch(12, 16), inch(16, 20), inch(20, 24)
    ]

    static let harmanDirectPositive: [PaperSize] = [
        inch(4, 5), inch(5, 7), inch(8, 10), inch(11, 14), inch(16, 20)
    ]

    /// Glossy, Satin and Pearl together; 3x3 in and 4x5 in are Glossy only.
    static let multigradeRCDeluxe: [PaperSize] = [
        inch(3, 3), inch(3.5, 5), inch(3.5, 5.5), inch(4, 5), cm(10, 15), inch(4, 6),
        cm(10.5, 14.8), inch(5, 7), inch(6.5, 8.5), cm(17.8, 24), inch(8, 10),
        inch(8.5, 11), cm(21, 29.7), cm(24, 30.5), inch(11, 14), inch(12, 16),
        inch(16, 20), inch(20, 24)
    ]

    static let multigradeRCPortfolio: [PaperSize] = [
        cm(10, 15), inch(5, 7), cm(17.8, 24), inch(8, 10), cm(24, 30.5),
        inch(11, 14), inch(12, 16), inch(16, 20)
    ]

    /// 16x20 in and 20x24 in are sold in Pearl only.
    static let multigradeRCWarmtone: [PaperSize] = [
        inch(5, 7), cm(17.8, 24), inch(8, 10), inch(8.5, 11), cm(24, 30.5),
        inch(11, 14), inch(12, 16), inch(16, 20), inch(20, 24)
    ]

    static let multigradeRCCooltone: [PaperSize] = [
        inch(5, 7), inch(8, 10), cm(24, 30.5), inch(11, 14), inch(12, 16)
    ]

    /// A4 is sold in Glossy only, 11x14 in in Fine Lustre only.
    static let kentmereVCSelect: [PaperSize] = [
        inch(5, 7), cm(17.8, 24), inch(8, 10), cm(21, 29.7), cm(24, 30.5), inch(11, 14)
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
            // List FOMA 04/25: česká verze tiskne nad 12 °C 35 min, anglická 30 min;
            // pod 12 °C obě 45 min. Uložen je delší (český) údaj.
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
            availableSizes: CatalogSheetSizes.harmanDirectPositive,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-deluxe",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Deluxe",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.multigradeRCDeluxe,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-portfolio",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Portfolio",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.multigradeRCPortfolio,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-warmtone",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Warmtone",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.multigradeRCWarmtone,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-rc-cooltone",
            manufacturer: "Ilford",
            name: "MULTIGRADE RC Cooltone",
            type: .resinCoated,
            availableSizes: CatalogSheetSizes.multigradeRCCooltone,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-classic",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Classic",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.ilfordFiberBase,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 45 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-cooltone",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Cooltone",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.ilfordFiberBase,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-fb-warmtone",
            manufacturer: "Ilford",
            name: "MULTIGRADE FB Warmtone",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.ilfordFiberBase,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 60 * 60)
            ]
        ),
        Paper(
            id: "ilford-multigrade-art-300",
            manufacturer: "Ilford",
            name: "MULTIGRADE ART 300",
            type: .fiberBased,
            availableSizes: CatalogSheetSizes.ilfordFiberBase,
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
            availableSizes: CatalogSheetSizes.kentmereVCSelect,
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 2 * 60)
            ]
        )
    ]
}
