import Foundation

public enum PaperType: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case resinCoated = "RC"
    case fiberBased = "FB"

    public var id: String { rawValue }
}

public struct Paper: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let manufacturer: String
    public let name: String
    public let type: PaperType
    public let availableSizes: [PaperSize]
    public let washRules: [WashRule]

    public var displayName: String {
        "\(manufacturer) \(name)"
    }

    public init(
        id: String,
        manufacturer: String,
        name: String,
        type: PaperType,
        availableSizes: [PaperSize],
        washRules: [WashRule]
    ) {
        self.id = id
        self.manufacturer = manufacturer
        self.name = name
        self.type = type
        self.availableSizes = availableSizes
        self.washRules = washRules
    }

    private enum CodingKeys: String, CodingKey {
        case id, manufacturer, name, type, availableSizes, washRules
    }

    public func washDuration(for waterTemperatureCelsius: Double) -> TimeInterval {
        if let rule = washRules.first(where: { $0.matches(temperatureCelsius: waterTemperatureCelsius) }) {
            return rule.duration
        }

        // Colder than any documented rule: washing only gets slower, never faster,
        // so fall back to the longest documented time instead of reporting 0 s.
        return washRules.map(\.duration).max() ?? 0
    }

}

public enum LengthUnit: String, Codable, Hashable, Sendable {
    case centimeters
    case inches

    public var symbol: String {
        switch self {
        case .centimeters: return "cm"
        case .inches: return "in"
        }
    }
}

public struct PaperSize: Identifiable, Codable, Hashable, Sendable {
    public let widthCentimeters: Double
    public let heightCentimeters: Double
    /// Unit the size is cut and sold in. ILFORD sells 8×10 in and 18×24 cm side by
    /// side, so each size is shown the way its datasheet prints it; the conversion
    /// is only added when the user works in the other unit.
    public let nativeUnit: LengthUnit

    /// Identity in tenths of a millimetre. Formatting the raw `Double`s produced ids
    /// like `7.619999999999999x25.4`, so the same piece of paper (catalog value vs.
    /// value computed from inches) compared as different and the picker lost its
    /// selection. The native unit is deliberately not part of the identity.
    public var id: String {
        "\(Self.tenthsOfMillimeter(widthCentimeters))x\(Self.tenthsOfMillimeter(heightCentimeters))"
    }

    /// Size as printed in the manufacturer's datasheet.
    public var displayName: String {
        displayName(in: nativeUnit)
    }

    public var areaSquareMeters: Double {
        (widthCentimeters / 100) * (heightCentimeters / 100)
    }

    public init(
        widthCentimeters: Double,
        heightCentimeters: Double,
        nativeUnit: LengthUnit = .centimeters
    ) {
        self.widthCentimeters = widthCentimeters
        self.heightCentimeters = heightCentimeters
        self.nativeUnit = nativeUnit
    }

    /// Size given in inches by the datasheet (4×5, 8×10, 16×20 …).
    public static func inches(width: Double, height: Double) -> PaperSize {
        PaperSize(
            widthCentimeters: width * 2.54,
            heightCentimeters: height * 2.54,
            nativeUnit: .inches
        )
    }

    public func displayName(in unit: LengthUnit) -> String {
        let divisor = unit == .inches ? 2.54 : 1
        let width = Self.formatted(widthCentimeters / divisor)
        let height = Self.formatted(heightCentimeters / divisor)
        return "\(width) x \(height) \(unit.symbol)"
    }

    private enum CodingKeys: String, CodingKey {
        case widthCentimeters, heightCentimeters, nativeUnit
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        widthCentimeters = try container.decode(Double.self, forKey: .widthCentimeters)
        heightCentimeters = try container.decode(Double.self, forKey: .heightCentimeters)
        nativeUnit = try container.decodeIfPresent(LengthUnit.self, forKey: .nativeUnit) ?? .centimeters
    }

    private static func formatted(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    private static func tenthsOfMillimeter(_ centimeters: Double) -> Int {
        Int((centimeters * 100).rounded())
    }
}

public struct WashRule: Codable, Hashable, Sendable {
    public let minimumTemperatureCelsius: Double?
    public let maximumTemperatureCelsius: Double?
    public let duration: TimeInterval

    public init(
        minimumTemperatureCelsius: Double? = nil,
        maximumTemperatureCelsius: Double? = nil,
        duration: TimeInterval
    ) {
        self.minimumTemperatureCelsius = minimumTemperatureCelsius
        self.maximumTemperatureCelsius = maximumTemperatureCelsius
        self.duration = duration
    }

    public func matches(temperatureCelsius: Double) -> Bool {
        if let minimumTemperatureCelsius, temperatureCelsius < minimumTemperatureCelsius {
            return false
        }

        if let maximumTemperatureCelsius, temperatureCelsius < maximumTemperatureCelsius {
            return true
        }

        return maximumTemperatureCelsius == nil
    }
}

/// Post-toning wash from the toner datasheet (RC vs FB). When a toner has none,
/// the paper's ordinary wash rules are used.
public struct PostToningWashRule: Codable, Hashable, Sendable {
    public let paperType: PaperType
    public let minimumTemperatureCelsius: Double?
    public let duration: TimeInterval

    public init(
        paperType: PaperType,
        minimumTemperatureCelsius: Double? = nil,
        duration: TimeInterval
    ) {
        self.paperType = paperType
        self.minimumTemperatureCelsius = minimumTemperatureCelsius
        self.duration = duration
    }

    public func matches(temperatureCelsius: Double) -> Bool {
        if let minimumTemperatureCelsius, temperatureCelsius < minimumTemperatureCelsius {
            return false
        }
        return true
    }
}

public enum ProcessPhase: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case developer
    case transferToStopBath
    case stopBath
    case transferToFixer
    case fixer
    /// Optional wash aid for fiber-base paper, between the fixer and the wash. The
    /// rinse comes first only when the maker of the wash aid gives a time for it.
    case transferToRinse
    case rinse
    case transferToWashAid
    case washAid
    case transferToWash
    case wash
    /// Two-bath toners only: bleach, then a wash, before the toning bath.
    case transferToBleach
    case bleach
    case transferToWashAfterBleach
    case washAfterBleach
    case transferToToning
    case toning
    case transferToWashAfterToning
    case washAfterToning
    /// Optional last bath after the final wash; the print is not washed afterwards.
    case transferToStabilizer
    case stabilizing
    /// Optional final rinse in a wetting agent after the last wash, just before
    /// drying. Left out when a stabiliser is used: that bath is the last one and
    /// the stabilisers in the catalog already contain a wetting agent.
    case transferToWettingAgent
    case wettingAgent

    public var id: String { rawValue }

    /// Titles shown to the user come from `AppCopy.phaseTitle(_:)`, never from the model.
    public var isTransfer: Bool {
        switch self {
        case .transferToStopBath, .transferToFixer, .transferToWash, .transferToToning,
             .transferToWashAfterToning, .transferToStabilizer, .transferToRinse, .transferToWashAid,
             .transferToBleach, .transferToWashAfterBleach, .transferToWettingAgent:
            return true
        default:
            return false
        }
    }
}

public enum ChemicalRole: String, Codable, Hashable, CaseIterable, Sendable {
    case developer
    case stopBath
    case fixer
    case toner
    /// Image-silver stabiliser: the optional last bath, used after the final wash.
    case stabilizer
    /// Wash aid (hypo clearing agent): optional bath for fiber-base paper between
    /// the fixer and the wash.
    case washAid
    /// Wetting agent: optional final rinse after the last wash, before drying.
    case wettingAgent

    /// Roles a session cannot be built without.
    public static let required: [ChemicalRole] = [.developer, .stopBath, .fixer]

    public var phase: ProcessPhase {
        switch self {
        case .developer:
            return .developer
        case .stopBath:
            return .stopBath
        case .fixer:
            return .fixer
        case .toner:
            return .toning
        case .stabilizer:
            return .stabilizing
        case .washAid:
            return .washAid
        case .wettingAgent:
            return .wettingAgent
        }
    }
}

/// A fixer bath (chemical + dilution) a maker names as a condition for a shorter wash.
public struct WashAidFixerCondition: Codable, Hashable, Sendable {
    public let fixerID: String
    public let ratio: String

    public init(fixerID: String, ratio: String) {
        self.fixerID = fixerID
        self.ratio = ratio
    }

    func matches(fixer: Chemical, dilution: ChemicalDilution) -> Bool {
        fixer.id == fixerID
            && dilution.normalizedRatio == ChemicalDilution(ratio: ratio).normalizedRatio
    }
}

/// What the maker of a wash aid says about the steps around its bath.
public struct WashAidProcedure: Codable, Hashable, Sendable {
    /// Timed wash in water between the fixer and the bath, when the maker asks for one.
    public let rinseBefore: TimeInterval?
    /// Final wash after the bath, in place of the paper's own wash time.
    public let washAfter: TimeInterval?
    /// Final wash after the bath as a share of the paper's own wash time (0.5 = half).
    public let washAfterFactor: Double?
    /// The maker gives the shortened wash for its own papers only.
    public let washAfterIsForOwnBrandOnly: Bool
    /// Coldest wash water the shortened wash is given for.
    public let washAfterMinimumTemperatureCelsius: Double?
    /// An even shorter final wash the maker gives only after one of
    /// `shortWashFixers` (ILFORD: 5 minutes after RAPID FIXER or HYPAM 1+4).
    public let shortWashAfter: TimeInterval?
    /// Fixer baths `shortWashAfter` is tied to. Optional so older files still decode.
    public let shortWashFixers: [WashAidFixerCondition]?

    public init(
        rinseBefore: TimeInterval? = nil,
        washAfter: TimeInterval? = nil,
        washAfterFactor: Double? = nil,
        washAfterIsForOwnBrandOnly: Bool = false,
        washAfterMinimumTemperatureCelsius: Double? = nil,
        shortWashAfter: TimeInterval? = nil,
        shortWashFixers: [WashAidFixerCondition]? = nil
    ) {
        self.rinseBefore = rinseBefore
        self.washAfter = washAfter
        self.washAfterFactor = washAfterFactor
        self.washAfterIsForOwnBrandOnly = washAfterIsForOwnBrandOnly
        self.washAfterMinimumTemperatureCelsius = washAfterMinimumTemperatureCelsius
        self.shortWashAfter = shortWashAfter
        self.shortWashFixers = shortWashFixers
    }
}

/// The wash between the two baths of a two-bath toner, by paper base.
public struct BleachWashRule: Codable, Hashable, Sendable {
    public let paperType: PaperType
    public let timeRange: TimeRange

    public init(paperType: PaperType, timeRange: TimeRange) {
        self.paperType = paperType
        self.timeRange = timeRange
    }
}

/// The first bath of a two-bath toner: the print is bleached (bath A), washed, and
/// only then toned (bath B). The dilution's own `timeRules` belong to bath B.
public struct BleachProcedure: Codable, Hashable, Sendable {
    /// Time in the bleach bath.
    public let timeRules: [ProcessingTimeRule]
    /// Wash after the bleach, before the toning bath.
    public let washRules: [BleachWashRule]

    public init(timeRules: [ProcessingTimeRule], washRules: [BleachWashRule]) {
        self.timeRules = timeRules
        self.washRules = washRules
    }
}

public struct ChemicalDilution: Identifiable, Codable, Hashable, Sendable {
    public let ratio: String
    public let timeRules: [ProcessingTimeRule]
    public let capacityRules: [ChemicalCapacityRule]
    public let postToningWashRules: [PostToningWashRule]
    /// Only on a wash aid: the rinse before it and the wash after it.
    public let washAid: WashAidProcedure?
    /// Only on a two-bath toner: the bleach bath and the wash that follow it.
    public let bleach: BleachProcedure?

    public var id: String { ratio }

    /// Used when a chemical arrives without any dilution (corrupt preset, future data file).
    public static let stock = ChemicalDilution(ratio: "stock")

    /// Stable key for the usage ledger: `1 + 9`, `1+9` and `Stock` must not create
    /// three separate histories for the same bath.
    public var normalizedRatio: String {
        ratio.lowercased().replacingOccurrences(of: " ", with: "")
    }

    public init(
        ratio: String,
        timeRules: [ProcessingTimeRule] = [],
        capacityRules: [ChemicalCapacityRule] = [],
        postToningWashRules: [PostToningWashRule] = [],
        washAid: WashAidProcedure? = nil,
        bleach: BleachProcedure? = nil
    ) {
        self.ratio = ratio
        self.timeRules = timeRules
        self.capacityRules = capacityRules
        self.postToningWashRules = postToningWashRules
        self.washAid = washAid
        self.bleach = bleach
    }

    private enum CodingKeys: String, CodingKey {
        case ratio, timeRules, capacityRules, postToningWashRules, washAid, bleach
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ratio = try container.decode(String.self, forKey: .ratio)
        timeRules = try container.decodeIfPresent([ProcessingTimeRule].self, forKey: .timeRules) ?? []
        capacityRules = try container.decodeIfPresent([ChemicalCapacityRule].self, forKey: .capacityRules) ?? []
        postToningWashRules = try container.decodeIfPresent(
            [PostToningWashRule].self,
            forKey: .postToningWashRules
        ) ?? []
        washAid = try container.decodeIfPresent(WashAidProcedure.self, forKey: .washAid)
        bleach = try container.decodeIfPresent(BleachProcedure.self, forKey: .bleach)
    }

    /// The bleach bath of a two-bath toner as a dilution of its own, so its time,
    /// temperatures and seal are resolved by the same rules as any other bath.
    public var bleachBath: ChemicalDilution? {
        bleach.map { ChemicalDilution(ratio: ratio, timeRules: $0.timeRules) }
    }

    /// Wash between the bleach and the toning bath. `nil` when this is no two-bath toner.
    public func bleachWashRange(for paper: Paper) -> TimeRange? {
        bleach?.washRules.first { $0.paperType == paper.type }?.timeRange
    }

    /// Final wash after this wash aid. It is never longer than the paper's own wash,
    /// and it stays the paper's own wash whenever the maker's shortened time does not
    /// cover this paper or this water temperature. The shortest time some makers give
    /// is tied to the fixer bath used, so it needs the fixer to be applied.
    public func washDurationAfterWashAid(
        for paper: Paper,
        waterTemperatureCelsius: Double,
        chemical: Chemical,
        fixer: Chemical? = nil,
        fixerDilution: ChemicalDilution? = nil
    ) -> TimeInterval {
        let paperWash = paper.washDuration(for: waterTemperatureCelsius)
        guard let washAid else { return paperWash }

        if let minimum = washAid.washAfterMinimumTemperatureCelsius, waterTemperatureCelsius < minimum {
            return paperWash
        }
        if washAid.washAfterIsForOwnBrandOnly,
           !DarkroomBrandFamily.sharesDocumentation(chemical.manufacturer, paper.manufacturer) {
            return paperWash
        }

        if let shortWashAfter = washAid.shortWashAfter,
           let fixer,
           let fixerDilution,
           washAid.shortWashFixers?.contains(where: {
               $0.matches(fixer: fixer, dilution: fixerDilution)
           }) == true {
            return min(paperWash, shortWashAfter)
        }

        if let washAfter = washAid.washAfter {
            return min(paperWash, washAfter)
        }
        if let factor = washAid.washAfterFactor {
            return min(paperWash, (paperWash * factor).rounded())
        }
        return paperWash
    }

    /// Wash after toning from this dilution's datasheet. `nil` means use the paper wash.
    public func postToningWashDuration(
        for paper: Paper,
        waterTemperatureCelsius: Double
    ) -> TimeInterval? {
        let matching = postToningWashRules.filter { $0.paperType == paper.type }
        guard !matching.isEmpty else { return nil }

        if let rule = matching.first(where: { $0.matches(temperatureCelsius: waterTemperatureCelsius) }) {
            return rule.duration
        }

        return matching.map(\.duration).max()
    }

    public func availableTemperatures(for paper: Paper, chemical: Chemical) -> [Double] {
        // A two-bath toner whose toning bath has no printed time is set up by the
        // temperature of its bleach.
        if timeRules.isEmpty, let bleachBath {
            return bleachBath.availableTemperatures(for: paper, chemical: chemical)
        }

        let temperatures = rules(for: paper, chemical: chemical)
            .map(\.temperatureCelsius)
        let uniqueTemperatures = Array(Set(temperatures)).sorted()

        guard let minimum = uniqueTemperatures.first,
              let maximum = uniqueTemperatures.last,
              minimum != maximum else {
            return uniqueTemperatures
        }

        return Array(Int(minimum.rounded())...Int(maximum.rounded())).map(Double.init)
    }

    /// True když pro papír existuje aspoň jedno explicitní pravidlo v datasheetu
    /// (podle `paperID`, jinak podle typu RC/FB – u vývojky jen stejné značky).
    /// Nezohledňuje teplotu.
    public func isDocumented(for paper: Paper, chemical: Chemical) -> Bool {
        !documentedRules(for: paper, chemical: chemical).isEmpty
            || (bleachBath?.isDocumented(for: paper, chemical: chemical) ?? false)
    }

    /// True když pro papír máme použitelné pravidlo – i když je to jen výrobcem
    /// doporučený odhad (`isEstimated`). Rozhoduje o tom, co se nabídne v pickeru;
    /// o pečeť vs. vykřičník rozhoduje `isDocumented`.
    public func isApplicable(for paper: Paper, chemical: Chemical) -> Bool {
        !applicableRules(for: paper, chemical: chemical).isEmpty
            || (bleachBath?.isApplicable(for: paper, chemical: chemical) ?? false)
    }

    /// True jen když je zobrazený čas **přesně** z datasheetu pro daný papír
    /// **a** zvolenou teplotu. Interpolace mezi teplotami (např. 34 °C mezi 30 a 35)
    /// nebo fallback z jiného papíru = false → vykřičník.
    public func isDocumented(
        for paper: Paper,
        temperatureCelsius: Double,
        chemical: Chemical
    ) -> Bool {
        documentedRules(for: paper, chemical: chemical)
            .contains { $0.temperatureCelsius == temperatureCelsius }
    }

    /// Teploty přímo uvedené v datasheetu pro daný papír (bez vyplnění mezikroků).
    public func documentedTemperatures(for paper: Paper, chemical: Chemical) -> [Double] {
        if timeRules.isEmpty, let bleachBath {
            return bleachBath.documentedTemperatures(for: paper, chemical: chemical)
        }

        return Array(
            Set(
                documentedRules(for: paper, chemical: chemical)
                    .map(\.temperatureCelsius)
            )
        ).sorted()
    }

    public func timeRange(
        for paper: Paper,
        temperatureCelsius: Double,
        chemical: Chemical
    ) -> TimeRange {
        let rules = rules(for: paper, chemical: chemical)

        if let exactRule = rules.first(where: { $0.temperatureCelsius == temperatureCelsius }) {
            return exactRule.timeRange
        }

        guard let firstRule = rules.first else {
            return TimeRange(seconds: 60)
        }

        if temperatureCelsius <= firstRule.temperatureCelsius {
            return firstRule.timeRange
        }

        guard let lastRule = rules.last else {
            return firstRule.timeRange
        }

        if temperatureCelsius >= lastRule.temperatureCelsius {
            return lastRule.timeRange
        }

        guard let upperRule = rules.first(where: { $0.temperatureCelsius > temperatureCelsius }),
              let lowerRule = rules.last(where: { $0.temperatureCelsius < temperatureCelsius }) else {
            return firstRule.timeRange
        }

        return TimeRange.interpolate(
            from: lowerRule.timeRange,
            at: lowerRule.temperatureCelsius,
            to: upperRule.timeRange,
            at: upperRule.temperatureCelsius,
            targetTemperature: temperatureCelsius
        )
    }

    /// Zbývající vydatnost v procentech. Vydatnost je vždy plošná kapacita
    /// **na litr** × objem roztoku, takže větší vana = víc papíru.
    public func capacityPercent(
        usages: [ChemicalUsageEntry],
        workingSolutionLiters: Double
    ) -> Int? {
        guard workingSolutionLiters > 0, !capacityRules.isEmpty else {
            return nil
        }

        var usedFraction = 0.0

        for usage in usages {
            guard let rule = capacityRule(for: usage) else {
                continue
            }

            let capacityArea = rule.squareMetersPerLiter * workingSolutionLiters
            guard capacityArea > 0 else { continue }

            usedFraction += usage.areaSquareMeters / capacityArea
        }

        let remainingRatio = max(0, 1 - usedFraction)
        return Int((remainingRatio * 100).rounded())
    }

    public func mixComponents(totalMilliliters: Int) -> DilutionMix {
        let normalizedRatio = ratio
            .lowercased()
            .replacingOccurrences(of: " ", with: "")

        if normalizedRatio == "stock" || normalizedRatio == "neředěný" || normalizedRatio == "working solution" {
            return DilutionMix(chemicalMilliliters: totalMilliliters, waterMilliliters: 0)
        }

        let parts = normalizedRatio
            .split(separator: "+")
            .compactMap { Double($0) }

        guard parts.count == 2 else {
            return DilutionMix(chemicalMilliliters: totalMilliliters, waterMilliliters: 0)
        }

        let chemicalParts = parts[0]
        let waterParts = parts[1]
        let allParts = chemicalParts + waterParts
        guard allParts > 0 else {
            return DilutionMix(chemicalMilliliters: totalMilliliters, waterMilliliters: 0)
        }

        let chemicalMilliliters = Int((Double(totalMilliliters) * chemicalParts / allParts).rounded())
        return DilutionMix(
            chemicalMilliliters: chemicalMilliliters,
            waterMilliliters: max(0, totalMilliliters - chemicalMilliliters)
        )
    }

    /// Kapacita pro konkrétní papír: nejdřív pravidlo přímo pro `paperID`
    /// (např. MG RC Cooltone má poloviční vydatnost vývojky), pak podle typu.
    private func capacityRule(for usage: ChemicalUsageEntry) -> ChemicalCapacityRule? {
        if let paperID = usage.paperID,
           let rule = capacityRules.first(where: { $0.paperID == paperID }) {
            return rule
        }

        return capacityRules.first { $0.paperID == nil && $0.paperType == usage.paperType }
    }

    /// Pravidla použitelná pro papír – i odhady (`isEstimated`):
    /// 1) explicitní `paperID`, jinak 2) `paperType`, pokud to role chemie dovolí
    /// (`Chemical.typeRulesApply`): vývojka, přerušovač a ustalovač u každé značky
    /// papíru. O pečeti rozhoduje až `documentedRules`.
    private func applicableRules(
        for paper: Paper,
        chemical: Chemical
    ) -> [ProcessingTimeRule] {
        let exactRules = timeRules.filter { $0.paperID == paper.id }
        if !exactRules.isEmpty {
            return exactRules
        }

        guard chemical.typeRulesApply(to: paper) else {
            return []
        }

        return timeRules.filter { $0.paperID == nil && $0.paperType == paper.type }
    }

    /// Pravidla, která jsou pro papír „oficiální“ – bez odhadů. Jen tyto smí
    /// zobrazit pečeť. Pravidlo podle typu (RC / FB) ji dostane jen tam, kde to
    /// role chemie dovolí (`Chemical.typeRulesAreDocumented`): obecný čas vývojky
    /// u papíru cizí značky se použije, ale pečeť nemá.
    private func documentedRules(
        for paper: Paper,
        chemical: Chemical
    ) -> [ProcessingTimeRule] {
        let typeRulesAreDocumented = chemical.typeRulesAreDocumented(for: paper)

        return applicableRules(for: paper, chemical: chemical).filter { rule in
            !rule.isEstimated && (rule.paperID != nil || typeRulesAreDocumented)
        }
    }

    /// Pravidla použitá pro výpočet času. Když pro kombinaci nic nemáme, bere se
    /// nejbližší příbuzná sada (stejný typ papíru), a to v deterministickém pořadí –
    /// dřív mohl výsledek záležet na pořadí v katalogu.
    private func rules(
        for paper: Paper,
        chemical: Chemical
    ) -> [ProcessingTimeRule] {
        let applicable = applicableRules(for: paper, chemical: chemical)
        if !applicable.isEmpty {
            return Self.deterministicallySorted(applicable)
        }

        let sameTypeRules = timeRules.filter { $0.paperType == paper.type }
        return Self.deterministicallySorted(sameTypeRules.isEmpty ? timeRules : sameTypeRules)
    }

    private static func deterministicallySorted(
        _ rules: [ProcessingTimeRule]
    ) -> [ProcessingTimeRule] {
        rules.sorted { lhs, rhs in
            if lhs.temperatureCelsius != rhs.temperatureCelsius {
                return lhs.temperatureCelsius < rhs.temperatureCelsius
            }
            if lhs.timeRange.recommended != rhs.timeRange.recommended {
                return lhs.timeRange.recommended < rhs.timeRange.recommended
            }
            return (lhs.paperID ?? "") < (rhs.paperID ?? "")
        }
    }
}

public struct DilutionMix: Codable, Hashable, Sendable {
    public let chemicalMilliliters: Int
    public let waterMilliliters: Int
}

public struct ChemicalCapacityRule: Codable, Hashable, Sendable {
    /// Nepovinné zúžení na jeden papír (datasheet uvádí u některých papírů
    /// odlišnou vydatnost než u zbytku typu).
    public let paperID: String?
    public let paperType: PaperType
    public let squareMetersPerLiter: Double

    public init(paperID: String? = nil, paperType: PaperType, squareMetersPerLiter: Double) {
        self.paperID = paperID
        self.paperType = paperType
        self.squareMetersPerLiter = squareMetersPerLiter
    }
}

public struct ChemicalUsageEntry: Codable, Hashable, Sendable {
    public let paperType: PaperType
    public let areaSquareMeters: Double
    /// Doplněno později; starší záznamy ho nemají a počítají se podle typu papíru.
    public let paperID: String?

    public init(paperType: PaperType, areaSquareMeters: Double, paperID: String? = nil) {
        self.paperType = paperType
        self.areaSquareMeters = areaSquareMeters
        self.paperID = paperID
    }

    /// Stejný záznam s přepočtenou plochou – používá se při změně objemu roztoku.
    public func scalingArea(by factor: Double) -> ChemicalUsageEntry {
        ChemicalUsageEntry(
            paperType: paperType,
            areaSquareMeters: areaSquareMeters * factor,
            paperID: paperID
        )
    }
}

public struct ProcessingTimeRule: Codable, Hashable, Sendable {
    public let paperID: String?
    public let paperType: PaperType?
    public let temperatureCelsius: Double
    public let timeRange: TimeRange
    /// `true` = čas není v datasheetu, jen odvozený/odhadnutý. Používá se pro výpočet,
    /// ale nikdy nesmí zobrazit pečeť „přesně dle dokumentace“.
    public let isEstimated: Bool

    public init(
        paperID: String? = nil,
        paperType: PaperType? = nil,
        temperatureCelsius: Double,
        timeRange: TimeRange,
        isEstimated: Bool = false
    ) {
        self.paperID = paperID
        self.paperType = paperType
        self.temperatureCelsius = temperatureCelsius
        self.timeRange = timeRange
        self.isEstimated = isEstimated
    }

    private enum CodingKeys: String, CodingKey {
        case paperID, paperType, temperatureCelsius, timeRange, isEstimated
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        paperID = try container.decodeIfPresent(String.self, forKey: .paperID)
        paperType = try container.decodeIfPresent(PaperType.self, forKey: .paperType)
        temperatureCelsius = try container.decode(Double.self, forKey: .temperatureCelsius)
        timeRange = try container.decode(TimeRange.self, forKey: .timeRange)
        isEstimated = try container.decodeIfPresent(Bool.self, forKey: .isEstimated) ?? false
    }
}

public struct TimeRange: Codable, Hashable, Sendable {
    public let minimum: TimeInterval
    public let maximum: TimeInterval
    /// The one time the maker recommends inside the range, when the sheet prints one
    /// next to it (ILFORD: "2 min, range 1½–3"). Absent when only a range is given.
    public let preferred: TimeInterval?

    /// The time the timer starts from: the maker's own recommendation when there is
    /// one, otherwise the middle of the range. A range a minute wide or more has no
    /// meaningful middle to the second, so that one is rounded to a quarter minute
    /// (45–180 s gives 2:00, not 1:53).
    public var recommended: TimeInterval {
        if let preferred {
            return preferred.rounded()
        }
        if minimum == maximum {
            return minimum.rounded()
        }

        let middle = (minimum + maximum) / 2
        guard maximum - minimum >= 60 else {
            return middle.rounded()
        }
        return min(max((middle / 15).rounded() * 15, minimum), maximum)
    }

    public init(seconds: TimeInterval) {
        self.minimum = seconds
        self.maximum = seconds
        self.preferred = nil
    }

    public init(minimum: TimeInterval, maximum: TimeInterval, recommended: TimeInterval? = nil) {
        self.minimum = minimum
        self.maximum = maximum
        self.preferred = recommended
    }

    public static func interpolate(
        from lowerRange: TimeRange,
        at lowerTemperature: Double,
        to upperRange: TimeRange,
        at upperTemperature: Double,
        targetTemperature: Double
    ) -> TimeRange {
        guard lowerTemperature != upperTemperature else {
            return lowerRange
        }

        let progress = (targetTemperature - lowerTemperature) / (upperTemperature - lowerTemperature)
        let minimum = lowerRange.minimum + ((upperRange.minimum - lowerRange.minimum) * progress)
        let maximum = lowerRange.maximum + ((upperRange.maximum - lowerRange.maximum) * progress)
        var preferred: TimeInterval?
        if let lower = lowerRange.preferred, let upper = upperRange.preferred {
            preferred = (lower + ((upper - lower) * progress)).rounded()
        }
        return TimeRange(minimum: minimum.rounded(), maximum: maximum.rounded(), recommended: preferred)
    }

    public var displayText: String {
        if minimum == maximum {
            return formatDuration(maximum)
        }

        return "\(formatDuration(minimum))-\(formatDuration(maximum))"
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(duration.rounded())
        return "\(totalSeconds) s"
    }
}

public struct Chemical: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let manufacturer: String
    public let name: String
    public let role: ChemicalRole
    public let dilutions: [ChemicalDilution]

    public var displayName: String {
        "\(manufacturer) \(name)"
    }

    /// Smí se pro papír použít pravidla psaná jen podle typu (RC / FB)?
    ///
    /// Vývojka, přerušovač i ustalovač ano, u papíru jakékoli značky: datasheet
    /// chemie udává obecný čas pro RC a baryt. Čas tónovače se drží značky papíru,
    /// resp. rodiny HARMAN. Stabilizátor chrání stříbro hotového obrazu, na značce
    /// papíru nezáleží. Pomocná lázeň na praní vyplavuje ustalovač z podložky, také
    /// bez ohledu na značku. Smáčedlo jen snižuje povrchové napětí vody na hotové
    /// fotografii, na značce papíru také nezáleží.
    func typeRulesApply(to paper: Paper) -> Bool {
        switch role {
        case .developer, .stopBath, .fixer, .stabilizer, .washAid, .wettingAgent:
            return true
        case .toner:
            return DarkroomBrandFamily.sharesDocumentation(manufacturer, paper.manufacturer)
        }
    }

    /// Mají pravidla podle typu pro tento papír pečeť „z datasheetu“?
    ///
    /// Přerušovač a ustalovač působí na podložku, ne na emulzi, takže jejich čas
    /// platí pro papír jakékoli značky. Čas vyvolání na emulzi závisí: obecný čas
    /// vývojky má pečeť jen u papíru stejné značky (rodiny HARMAN); u cizí značky
    /// se nabídne bez ní.
    func typeRulesAreDocumented(for paper: Paper) -> Bool {
        switch role {
        case .stopBath, .fixer, .stabilizer, .washAid, .wettingAgent:
            return true
        case .developer, .toner:
            return DarkroomBrandFamily.sharesDocumentation(manufacturer, paper.manufacturer)
        }
    }

    /// True když je pro daný papír zdokumentovaná alespoň jedna kombinace (ředění):
    /// explicitní `paperID`, nebo pravidlo podle typu tam, kde ho role dovolí
    /// (viz `typeRulesApply`).
    public func isDocumented(for paper: Paper) -> Bool {
        if dilutions.contains(where: {
            $0.isDocumented(for: paper, chemical: self)
        }) {
            return true
        }

        // Tónovače často nemají pevný čas, ale mají vydatnost podle typu papíru.
        guard role == .toner,
              DarkroomBrandFamily.sharesDocumentation(manufacturer, paper.manufacturer) else {
            return false
        }

        return dilutions.contains { dilution in
            dilution.capacityRules.contains { $0.paperType == paper.type }
        }
    }

    /// True když pro papír existuje použitelný čas nebo vydatnost – včetně
    /// výrobcem odvozených odhadů. Podle toho se chemie nabízí v pickeru.
    public func isApplicable(for paper: Paper) -> Bool {
        if dilutions.contains(where: {
            $0.isApplicable(for: paper, chemical: self)
        }) {
            return true
        }

        // Smáčedlo nemá tištěný čas („pár sekund“) a jen snižuje povrchové napětí
        // oplachové vody, takže se hodí k papíru jakékoli značky i podložky.
        if role == .wettingAgent {
            return !dilutions.isEmpty
        }

        // Tónovač s vydatností nebo časem podle typu papíru je použitelný
        // i na papír jiné značky (datasheet Selenium: RC i FB obecně).
        guard role == .toner else {
            return false
        }

        return dilutions.contains { dilution in
            dilution.timeRules.contains { $0.paperID == nil && $0.paperType == paper.type }
                || dilution.capacityRules.contains { $0.paperID == nil && $0.paperType == paper.type }
        }
    }

    public func preferredDilution(for paper: Paper) -> ChemicalDilution {
        dilutions.first { $0.isDocumented(for: paper, chemical: self) }
            ?? dilutions.first { $0.isApplicable(for: paper, chemical: self) }
            ?? dilutions.first
            ?? .stock
    }

    public init(
        id: String,
        manufacturer: String,
        name: String,
        role: ChemicalRole,
        dilutions: [ChemicalDilution]
    ) {
        self.id = id
        self.manufacturer = manufacturer
        self.name = name
        self.role = role
        self.dilutions = dilutions
    }
}

/// Ilford / Kentmere / HARMAN sdílí datasheetovou kompatibilitu chemie ↔ papír.
enum DarkroomBrandFamily {
    static func sharesDocumentation(_ lhs: String, _ rhs: String) -> Bool {
        if lhs.caseInsensitiveCompare(rhs) == .orderedSame {
            return true
        }
        return isHarmanFamily(lhs) && isHarmanFamily(rhs)
    }

    static func isHarmanFamily(_ manufacturer: String) -> Bool {
        switch manufacturer.lowercased() {
        case "ilford", "kentmere", "harman":
            return true
        default:
            return false
        }
    }
}

public struct TimedProcessPhase: Identifiable, Codable, Hashable, Sendable {
    public let phase: ProcessPhase
    public let duration: TimeInterval
    public let requiresManualContinue: Bool

    public var id: ProcessPhase { phase }

    public init(phase: ProcessPhase, duration: TimeInterval, requiresManualContinue: Bool = false) {
        self.phase = phase
        self.duration = duration
        self.requiresManualContinue = requiresManualContinue
    }

    private enum CodingKeys: String, CodingKey {
        case phase, duration, requiresManualContinue
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        phase = try container.decode(ProcessPhase.self, forKey: .phase)
        duration = try container.decode(TimeInterval.self, forKey: .duration)
        requiresManualContinue = try container.decodeIfPresent(Bool.self, forKey: .requiresManualContinue) ?? false
    }
}

public struct DevelopmentSession: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var paper: Paper
    public var paperSize: PaperSize
    public var testStripPaper: Paper
    public var testStripPaperSize: PaperSize
    /// When off (the default), a test strip ends after fixer: no last transfer, no wash.
    public var isTestStripWashEnabled: Bool
    public var developer: Chemical
    public var developerDilution: ChemicalDilution
    public var stopBath: Chemical
    public var stopBathDilution: ChemicalDilution
    public var fixer: Chemical
    public var fixerDilution: ChemicalDilution
    public var developerTemperatureCelsius: Double
    public var stopBathTemperatureCelsius: Double
    public var fixerTemperatureCelsius: Double
    public var developerVolumeMilliliters: Int
    public var stopBathVolumeMilliliters: Int
    public var fixerVolumeMilliliters: Int
    public var transferAfterDeveloperDuration: TimeInterval
    public var transferAfterStopBathDuration: TimeInterval
    public var transferAfterFixerDuration: TimeInterval
    public var transferAfterWashDuration: TimeInterval
    public var transferAfterToningDuration: TimeInterval
    public var washTemperatureCelsius: Double
    public var isToningEnabled: Bool
    /// Visual (no printed time) toning waits for RESUME instead of counting down.
    public var isToningManualContinue: Bool
    public var toner: Chemical?
    public var tonerDilution: ChemicalDilution?
    public var toningTemperatureCelsius: Double
    public var toningVolumeMilliliters: Int
    public var toningDuration: TimeInterval
    /// Optional stabiliser bath after the last wash (after toning, when that is on).
    /// Optional wash aid between the fixer and the wash. Fiber-base paper only:
    /// on resin-coated paper it is ignored even when switched on.
    public var isWashAidEnabled: Bool
    public var washAid: Chemical?
    public var washAidDilution: ChemicalDilution?
    public var washAidVolumeMilliliters: Int
    public var isStabilizingEnabled: Bool
    public var stabilizer: Chemical?
    public var stabilizerDilution: ChemicalDilution?
    public var stabilizerVolumeMilliliters: Int
    /// Optional final rinse in a wetting agent after the last wash. Ignored while a
    /// stabiliser is in use, see `activeWettingAgent`.
    public var isWettingAgentEnabled: Bool
    public var wettingAgent: Chemical?
    public var wettingAgentDilution: ChemicalDilution?
    public var wettingAgentVolumeMilliliters: Int
    public var phaseDurationOverrides: [ProcessPhase: TimeInterval]

    public init(
        id: UUID = UUID(),
        paper: Paper,
        paperSize: PaperSize,
        testStripPaper: Paper? = nil,
        testStripPaperSize: PaperSize? = nil,
        isTestStripWashEnabled: Bool = false,
        developer: Chemical,
        developerDilution: ChemicalDilution,
        stopBath: Chemical,
        stopBathDilution: ChemicalDilution,
        fixer: Chemical,
        fixerDilution: ChemicalDilution,
        developerTemperatureCelsius: Double,
        stopBathTemperatureCelsius: Double,
        fixerTemperatureCelsius: Double,
        developerVolumeMilliliters: Int = 1_000,
        stopBathVolumeMilliliters: Int = 1_000,
        fixerVolumeMilliliters: Int = 1_000,
        transferAfterDeveloperDuration: TimeInterval = 10,
        transferAfterStopBathDuration: TimeInterval = 10,
        transferAfterFixerDuration: TimeInterval = 10,
        transferAfterWashDuration: TimeInterval = 10,
        transferAfterToningDuration: TimeInterval = 10,
        washTemperatureCelsius: Double = 20,
        isToningEnabled: Bool = false,
        isToningManualContinue: Bool = true,
        toner: Chemical? = nil,
        tonerDilution: ChemicalDilution? = nil,
        toningTemperatureCelsius: Double = 25,
        toningVolumeMilliliters: Int = 5_000,
        toningDuration: TimeInterval = 300,
        isStabilizingEnabled: Bool = false,
        stabilizer: Chemical? = nil,
        stabilizerDilution: ChemicalDilution? = nil,
        stabilizerVolumeMilliliters: Int = 1_000,
        isWashAidEnabled: Bool = false,
        washAid: Chemical? = nil,
        washAidDilution: ChemicalDilution? = nil,
        washAidVolumeMilliliters: Int = 1_000,
        isWettingAgentEnabled: Bool = false,
        wettingAgent: Chemical? = nil,
        wettingAgentDilution: ChemicalDilution? = nil,
        wettingAgentVolumeMilliliters: Int = 1_000,
        phaseDurationOverrides: [ProcessPhase: TimeInterval] = [:]
    ) {
        self.id = id
        self.paper = paper
        self.paperSize = paperSize
        self.testStripPaper = testStripPaper ?? paper
        self.testStripPaperSize = testStripPaperSize
            ?? (testStripPaper ?? paper).availableSizes.first
            ?? PaperSize(widthCentimeters: 2.5, heightCentimeters: 10)
        self.isTestStripWashEnabled = isTestStripWashEnabled
        self.developer = developer
        self.developerDilution = developerDilution
        self.stopBath = stopBath
        self.stopBathDilution = stopBathDilution
        self.fixer = fixer
        self.fixerDilution = fixerDilution
        self.developerTemperatureCelsius = developerTemperatureCelsius
        self.stopBathTemperatureCelsius = stopBathTemperatureCelsius
        self.fixerTemperatureCelsius = fixerTemperatureCelsius
        self.developerVolumeMilliliters = developerVolumeMilliliters
        self.stopBathVolumeMilliliters = stopBathVolumeMilliliters
        self.fixerVolumeMilliliters = fixerVolumeMilliliters
        self.transferAfterDeveloperDuration = transferAfterDeveloperDuration
        self.transferAfterStopBathDuration = transferAfterStopBathDuration
        self.transferAfterFixerDuration = transferAfterFixerDuration
        self.transferAfterWashDuration = transferAfterWashDuration
        self.transferAfterToningDuration = transferAfterToningDuration
        self.washTemperatureCelsius = washTemperatureCelsius
        self.isToningEnabled = isToningEnabled
        self.isToningManualContinue = isToningManualContinue
        self.toner = toner
        self.tonerDilution = tonerDilution
        self.toningTemperatureCelsius = toningTemperatureCelsius
        self.toningVolumeMilliliters = toningVolumeMilliliters
        self.toningDuration = toningDuration
        self.isStabilizingEnabled = isStabilizingEnabled
        self.stabilizer = stabilizer
        self.stabilizerDilution = stabilizerDilution
        self.stabilizerVolumeMilliliters = stabilizerVolumeMilliliters
        self.isWashAidEnabled = isWashAidEnabled
        self.washAid = washAid
        self.washAidDilution = washAidDilution
        self.washAidVolumeMilliliters = washAidVolumeMilliliters
        self.isWettingAgentEnabled = isWettingAgentEnabled
        self.wettingAgent = wettingAgent
        self.wettingAgentDilution = wettingAgentDilution
        self.wettingAgentVolumeMilliliters = wettingAgentVolumeMilliliters
        self.phaseDurationOverrides = phaseDurationOverrides
    }

    /// Session pro běh proužkové zkoušky – časy i vydatnost berou typ/rozměr ze sekce Papír zkouška.
    public func testStripRunSession() -> DevelopmentSession {
        var copy = self
        copy.paper = testStripPaper
        copy.paperSize = testStripPaperSize
        if !isTestStripWashEnabled {
            copy.isToningEnabled = false
        }
        // A test strip is thrown away: protecting its silver for decades is pointless,
        // and so is washing it to archival standard.
        copy.isStabilizingEnabled = false
        copy.isWashAidEnabled = false
        copy.isWettingAgentEnabled = false
        return copy
    }

    // Zpětně kompatibilní dekódování – starší presety nemají nové klíče,
    // proto pro chybějící hodnoty dosadíme rozumné výchozí hodnoty.
    private enum CodingKeys: String, CodingKey {
        case id, paper, paperSize, testStripPaper, testStripPaperSize, isTestStripWashEnabled
        case developer, developerDilution
        case stopBath, stopBathDilution, fixer, fixerDilution
        case developerTemperatureCelsius, stopBathTemperatureCelsius, fixerTemperatureCelsius
        case developerVolumeMilliliters, stopBathVolumeMilliliters, fixerVolumeMilliliters
        case transferAfterDeveloperDuration, transferAfterStopBathDuration, transferAfterFixerDuration
        case transferAfterWashDuration, transferAfterToningDuration
        case washTemperatureCelsius, isToningEnabled, isToningManualContinue, toner, tonerDilution
        case toningTemperatureCelsius, toningVolumeMilliliters, toningDuration
        case isStabilizingEnabled, stabilizer, stabilizerDilution, stabilizerVolumeMilliliters
        case isWashAidEnabled, washAid, washAidDilution, washAidVolumeMilliliters
        case isWettingAgentEnabled, wettingAgent, wettingAgentDilution, wettingAgentVolumeMilliliters
        case phaseDurationOverrides
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        paper = try container.decode(Paper.self, forKey: .paper)
        paperSize = try container.decode(PaperSize.self, forKey: .paperSize)
        testStripPaper = try container.decodeIfPresent(Paper.self, forKey: .testStripPaper) ?? paper
        testStripPaperSize = try container.decodeIfPresent(PaperSize.self, forKey: .testStripPaperSize)
            ?? testStripPaper.availableSizes.first
            ?? PaperSize(widthCentimeters: 2.5, heightCentimeters: 10)
        isTestStripWashEnabled = try container.decodeIfPresent(Bool.self, forKey: .isTestStripWashEnabled) ?? false
        developer = try container.decode(Chemical.self, forKey: .developer)
        developerDilution = try container.decode(ChemicalDilution.self, forKey: .developerDilution)
        stopBath = try container.decode(Chemical.self, forKey: .stopBath)
        stopBathDilution = try container.decode(ChemicalDilution.self, forKey: .stopBathDilution)
        fixer = try container.decode(Chemical.self, forKey: .fixer)
        fixerDilution = try container.decode(ChemicalDilution.self, forKey: .fixerDilution)
        developerTemperatureCelsius = try container.decode(Double.self, forKey: .developerTemperatureCelsius)
        stopBathTemperatureCelsius = try container.decode(Double.self, forKey: .stopBathTemperatureCelsius)
        fixerTemperatureCelsius = try container.decode(Double.self, forKey: .fixerTemperatureCelsius)
        developerVolumeMilliliters = try container.decode(Int.self, forKey: .developerVolumeMilliliters)
        stopBathVolumeMilliliters = try container.decode(Int.self, forKey: .stopBathVolumeMilliliters)
        fixerVolumeMilliliters = try container.decode(Int.self, forKey: .fixerVolumeMilliliters)
        transferAfterDeveloperDuration = try container.decode(TimeInterval.self, forKey: .transferAfterDeveloperDuration)
        transferAfterStopBathDuration = try container.decode(TimeInterval.self, forKey: .transferAfterStopBathDuration)
        transferAfterFixerDuration = try container.decode(TimeInterval.self, forKey: .transferAfterFixerDuration)
        transferAfterWashDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .transferAfterWashDuration)
            ?? transferAfterFixerDuration
        transferAfterToningDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .transferAfterToningDuration)
            ?? transferAfterFixerDuration
        washTemperatureCelsius = try container.decodeIfPresent(Double.self, forKey: .washTemperatureCelsius)
            ?? fixerTemperatureCelsius
        isToningEnabled = try container.decodeIfPresent(Bool.self, forKey: .isToningEnabled) ?? false
        isToningManualContinue = try container.decodeIfPresent(Bool.self, forKey: .isToningManualContinue) ?? true
        toner = try container.decodeIfPresent(Chemical.self, forKey: .toner)
        tonerDilution = try container.decodeIfPresent(ChemicalDilution.self, forKey: .tonerDilution)
        toningTemperatureCelsius = try container.decodeIfPresent(Double.self, forKey: .toningTemperatureCelsius) ?? 25
        toningVolumeMilliliters = try container.decodeIfPresent(Int.self, forKey: .toningVolumeMilliliters) ?? 5_000
        toningDuration = try container.decodeIfPresent(TimeInterval.self, forKey: .toningDuration) ?? 300
        isStabilizingEnabled = try container.decodeIfPresent(Bool.self, forKey: .isStabilizingEnabled) ?? false
        stabilizer = try container.decodeIfPresent(Chemical.self, forKey: .stabilizer)
        stabilizerDilution = try container.decodeIfPresent(ChemicalDilution.self, forKey: .stabilizerDilution)
        stabilizerVolumeMilliliters = try container.decodeIfPresent(Int.self, forKey: .stabilizerVolumeMilliliters)
            ?? 1_000
        isWashAidEnabled = try container.decodeIfPresent(Bool.self, forKey: .isWashAidEnabled) ?? false
        washAid = try container.decodeIfPresent(Chemical.self, forKey: .washAid)
        washAidDilution = try container.decodeIfPresent(ChemicalDilution.self, forKey: .washAidDilution)
        washAidVolumeMilliliters = try container.decodeIfPresent(Int.self, forKey: .washAidVolumeMilliliters)
            ?? 1_000
        isWettingAgentEnabled = try container.decodeIfPresent(Bool.self, forKey: .isWettingAgentEnabled) ?? false
        wettingAgent = try container.decodeIfPresent(Chemical.self, forKey: .wettingAgent)
        wettingAgentDilution = try container.decodeIfPresent(ChemicalDilution.self, forKey: .wettingAgentDilution)
        wettingAgentVolumeMilliliters = try container.decodeIfPresent(
            Int.self,
            forKey: .wettingAgentVolumeMilliliters
        ) ?? 1_000
        phaseDurationOverrides = try container.decodeIfPresent(
            [ProcessPhase: TimeInterval].self,
            forKey: .phaseDurationOverrides
        ) ?? [:]
    }

    public func resolvedPhases(forTestStrip: Bool = false) -> [TimedProcessPhase] {
        let includeWash = !forTestStrip || isTestStripWashEnabled
        var phases: [TimedProcessPhase] = [
            TimedProcessPhase(
                phase: .developer,
                duration: duration(
                    for: .developer,
                    defaultDuration: developerDilution
                        .timeRange(
                            for: paper,
                            temperatureCelsius: developerTemperatureCelsius,
                            chemical: developer
                        )
                        .recommended
                )
            ),
            TimedProcessPhase(
                phase: .transferToStopBath,
                duration: duration(for: .transferToStopBath, defaultDuration: transferAfterDeveloperDuration)
            ),
            TimedProcessPhase(
                phase: .stopBath,
                duration: duration(
                    for: .stopBath,
                    defaultDuration: stopBathDilution
                        .timeRange(
                            for: paper,
                            temperatureCelsius: stopBathTemperatureCelsius,
                            chemical: stopBath
                        )
                        .recommended
                )
            ),
            TimedProcessPhase(
                phase: .transferToFixer,
                duration: duration(for: .transferToFixer, defaultDuration: transferAfterStopBathDuration)
            ),
            TimedProcessPhase(
                phase: .fixer,
                duration: duration(
                    for: .fixer,
                    defaultDuration: fixerDilution
                        .timeRange(
                            for: paper,
                            temperatureCelsius: fixerTemperatureCelsius,
                            chemical: fixer
                        )
                        .recommended
                )
            )
        ]

        if includeWash {
            let washAidBath = forTestStrip ? nil : activeWashAid

            if let washAidBath {
                if let rinse = washAidBath.dilution.washAid?.rinseBefore {
                    phases.append(
                        TimedProcessPhase(
                            phase: .transferToRinse,
                            duration: duration(for: .transferToRinse, defaultDuration: transferAfterFixerDuration)
                        )
                    )
                    phases.append(
                        TimedProcessPhase(
                            phase: .rinse,
                            duration: duration(for: .rinse, defaultDuration: rinse)
                        )
                    )
                }

                phases.append(
                    TimedProcessPhase(
                        phase: .transferToWashAid,
                        duration: duration(for: .transferToWashAid, defaultDuration: transferAfterFixerDuration)
                    )
                )
                phases.append(
                    TimedProcessPhase(
                        phase: .washAid,
                        duration: duration(
                            for: .washAid,
                            defaultDuration: washAidBath.dilution
                                .timeRange(
                                    for: paper,
                                    temperatureCelsius: Self.washAidTemperatureCelsius,
                                    chemical: washAidBath.chemical
                                )
                                .recommended
                        )
                    )
                )
            }

            phases.append(
                TimedProcessPhase(
                    phase: .transferToWash,
                    duration: duration(for: .transferToWash, defaultDuration: transferAfterFixerDuration)
                )
            )
            phases.append(
                TimedProcessPhase(
                    phase: .wash,
                    duration: duration(
                        for: .wash,
                        defaultDuration: washAidBath.map {
                            $0.dilution.washDurationAfterWashAid(
                                for: paper,
                                waterTemperatureCelsius: washTemperatureCelsius,
                                chemical: $0.chemical,
                                fixer: fixer,
                                fixerDilution: fixerDilution
                            )
                        } ?? paper.washDuration(for: washTemperatureCelsius)
                    )
                )
            )

            if isToningEnabled {
                // A two-bath toner bleaches the print first and washes it before the
                // toning bath; the transfers reuse the times set for toning.
                if let toner, let tonerDilution, let bleachBath = tonerDilution.bleachBath {
                    phases.append(
                        TimedProcessPhase(
                            phase: .transferToBleach,
                            duration: duration(for: .transferToBleach, defaultDuration: transferAfterWashDuration)
                        )
                    )
                    phases.append(
                        TimedProcessPhase(
                            phase: .bleach,
                            duration: duration(
                                for: .bleach,
                                defaultDuration: bleachBath
                                    .timeRange(
                                        for: paper,
                                        temperatureCelsius: toningTemperatureCelsius,
                                        chemical: toner
                                    )
                                    .recommended
                            )
                        )
                    )
                    phases.append(
                        TimedProcessPhase(
                            phase: .transferToWashAfterBleach,
                            duration: duration(
                                for: .transferToWashAfterBleach,
                                defaultDuration: transferAfterToningDuration
                            )
                        )
                    )
                    phases.append(
                        TimedProcessPhase(
                            phase: .washAfterBleach,
                            duration: duration(
                                for: .washAfterBleach,
                                defaultDuration: tonerDilution.bleachWashRange(for: paper)?.recommended
                                    ?? paper.washDuration(for: washTemperatureCelsius)
                            )
                        )
                    )
                }

                phases.append(
                    TimedProcessPhase(
                        phase: .transferToToning,
                        duration: duration(for: .transferToToning, defaultDuration: transferAfterWashDuration)
                    )
                )
                let waitsForContinue = waitsForVisualToningContinue
                phases.append(
                    TimedProcessPhase(
                        phase: .toning,
                        duration: waitsForContinue
                            ? 0
                            : duration(for: .toning, defaultDuration: datasheetToningDuration),
                        requiresManualContinue: waitsForContinue
                    )
                )
                phases.append(
                    TimedProcessPhase(
                        phase: .transferToWashAfterToning,
                        duration: duration(
                            for: .transferToWashAfterToning,
                            defaultDuration: transferAfterToningDuration
                        )
                    )
                )
                phases.append(
                    TimedProcessPhase(
                        phase: .washAfterToning,
                        duration: duration(for: .washAfterToning, defaultDuration: datasheetWashAfterToningDuration)
                    )
                )
            }

            // Always last: the print goes from the final wash into the stabiliser and is
            // not washed again.
            if isStabilizingEnabled, let stabilizer, let stabilizerDilution {
                phases.append(
                    TimedProcessPhase(
                        phase: .transferToStabilizer,
                        duration: duration(for: .transferToStabilizer, defaultDuration: transferAfterWashDuration)
                    )
                )
                phases.append(
                    TimedProcessPhase(
                        phase: .stabilizing,
                        duration: duration(
                            for: .stabilizing,
                            defaultDuration: stabilizerDilution
                                .timeRange(
                                    for: paper,
                                    temperatureCelsius: Self.stabilizerTemperatureCelsius,
                                    chemical: stabilizer
                                )
                                .recommended
                        )
                    )
                )
            }

            // The final rinse before drying. Never together with a stabiliser, which
            // has to stay in the print and is not rinsed.
            if let wettingBath = forTestStrip ? nil : activeWettingAgent {
                phases.append(
                    TimedProcessPhase(
                        phase: .transferToWettingAgent,
                        duration: duration(for: .transferToWettingAgent, defaultDuration: transferAfterWashDuration)
                    )
                )
                // Makers print no time for the rinse ("a few seconds, the time is not
                // critical"), so without a time of the user's own the step waits for
                // a tap instead of counting down a number nobody printed.
                let seconds = wettingAgentDuration(for: wettingBath)
                phases.append(
                    TimedProcessPhase(
                        phase: .wettingAgent,
                        duration: seconds ?? 0,
                        requiresManualContinue: seconds == nil
                    )
                )
            }
        }

        return phases
    }

    /// Makers give one stabilising time with no temperature; rules are listed at 20 °C.
    public static let stabilizerTemperatureCelsius: Double = 20

    /// Wash-aid times are given for the whole working range; rules are listed at 20 °C.
    public static let washAidTemperatureCelsius: Double = 20

    /// Makers give no temperature for the final rinse; rules are listed at 20 °C.
    public static let wettingAgentTemperatureCelsius: Double = 20

    /// Time in the wetting agent: the user's own time when one is set, else the
    /// maker's printed time. `nil` when neither exists, which is the case for a
    /// rinse documented only as "a few seconds".
    private func wettingAgentDuration(
        for bath: (chemical: Chemical, dilution: ChemicalDilution)
    ) -> TimeInterval? {
        if let manual = phaseDurationOverrides[.wettingAgent], manual > 0 {
            return manual
        }
        guard !bath.dilution.timeRules.isEmpty else {
            return nil
        }
        return bath.dilution
            .timeRange(
                for: paper,
                temperatureCelsius: Self.wettingAgentTemperatureCelsius,
                chemical: bath.chemical
            )
            .recommended
    }

    /// True when the stabiliser bath really takes part: switched on and chosen.
    public var isStabilizerActive: Bool {
        isStabilizingEnabled && stabilizer != nil && stabilizerDilution != nil
    }

    /// The wetting agent that really takes part: switched on, chosen, and no
    /// stabiliser in use. A stabiliser is the last bath and must not be rinsed out,
    /// and ADOX Adostab and Moersch Lobostab are wetting agents themselves.
    public var activeWettingAgent: (chemical: Chemical, dilution: ChemicalDilution)? {
        guard isWettingAgentEnabled, !isStabilizerActive, let wettingAgent, let wettingAgentDilution else {
            return nil
        }
        return (wettingAgent, wettingAgentDilution)
    }

    /// The wash aid that really takes part: switched on, chosen, and the paper is
    /// fiber-base. Resin-coated paper washes in minutes and makers advise against it.
    public var activeWashAid: (chemical: Chemical, dilution: ChemicalDilution)? {
        guard isWashAidEnabled, paper.type == .fiberBased, let washAid, let washAidDilution else {
            return nil
        }
        return (washAid, washAidDilution)
    }

    /// Datasheet time for the chosen toner/dilution/paper/temperature.
    /// Visual-only dilutions (no printed time) wait for RESUME, or run 3 minutes
    /// if manual continue is off.
    private var datasheetToningDuration: TimeInterval {
        guard let toner, let tonerDilution, !tonerDilution.timeRules.isEmpty else {
            return 180
        }

        return tonerDilution
            .timeRange(
                for: paper,
                temperatureCelsius: toningTemperatureCelsius,
                chemical: toner
            )
            .recommended
    }

    private var waitsForVisualToningContinue: Bool {
        isToningManualContinue && (tonerDilution?.timeRules.isEmpty ?? true)
    }

    private var datasheetWashAfterToningDuration: TimeInterval {
        tonerDilution?.postToningWashDuration(
            for: paper,
            waterTemperatureCelsius: washTemperatureCelsius
        ) ?? paper.washDuration(for: washTemperatureCelsius)
    }

    private func duration(for phase: ProcessPhase, defaultDuration: TimeInterval) -> TimeInterval {
        phaseDurationOverrides[phase] ?? defaultDuration
    }
}
