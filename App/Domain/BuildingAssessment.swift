import Foundation

/// A finding together with the inspection that recorded it.
struct LocatedFinding: Sendable, Identifiable {
    let finding: Finding
    let inspection: Inspection

    var id: String { finding.id }
}

/// Data spec 5.3.
enum PartialReason: Equatable, Sendable {
    case lowCoverage(percent: Int)
    case missingCritical
    case noCommonAreas
    case stale(completeAtIssue: Bool)
    case cityOnly

    var text: String {
        switch self {
        case .lowCoverage(let percent): "\(percent)% of checks assessed. A full grade needs 80%."
        case .missingCritical: "Some critical checks weren't assessed."
        case .noCommonAreas: "A full grade needs the common areas inspected, which requires the owner's permission."
        case .stale(true): "This inspection is more than 18 months old. Its grade stays in the inspection history."
        case .stale(false): "This inspection is more than 18 months old."
        case .cityOnly: "Only a City inspection is on record. City inspections check the housing code and never produce a grade."
        }
    }
}

/// Data spec 4, ValueState.
enum ValueState: String, Codable, Sendable {
    case great, good, fair, poor
    case unavailableOpenSafetyIssue, unavailableNoFullGrade, unavailableOutOfDate, unavailableNotEnoughData
    case rentOnly

    var isRated: Bool { [.great, .good, .fair, .poor].contains(self) }

    var text: String {
        switch self {
        case .great: "Great value"
        case .good: "Good value"
        case .fair: "Fair value"
        case .poor: "Poor value"
        case .unavailableOpenSafetyIssue: "Value for rent unavailable · open safety issue"
        case .unavailableNoFullGrade: "Value for rent unavailable · no full grade yet"
        case .unavailableOutOfDate: "Value for rent unavailable · rent data out of date"
        case .unavailableNotEnoughData: "Value for rent unavailable · not enough rent data"
        case .rentOnly: "Rent shown without a value label until this building is inspected."
        }
    }
}

/// Data spec 5.4 and 7.13.
enum InspectionResult: Equatable, Sendable {
    case graded(Grade, score: Int)
    case partial
    case city(findingCount: Int)
    case ownerChecklist

    var text: String {
        switch self {
        case .graded(let grade, let score): "Grade \(grade.rawValue) · \(score)/100"
        case .partial: "Partial record"
        case .city(0): "No grade (City visit) · no findings"
        case .city(1): "No grade (City visit) · 1 finding"
        case .city(let count): "No grade (City visit) · \(count) findings"
        case .ownerChecklist: "No grade"
        }
    }

    /// "Grade B, 85 out of 100"; other results read as shown.
    var accessibilityText: String {
        if case .graded(let grade, let score) = self { return "Grade \(grade.rawValue), \(score) out of 100" }
        return text
    }
}

/// Data spec 7.2: the signed difference between a building's rent and its neighborhood median.
struct RentComparison: Sendable {
    let percent: Int
    let difference: Int
    let neighborhoodName: String
    let asOf: YearMonth

    /// "13% below comparable Southside rents · Aug 2026"
    var line: String {
        let phrase = if percent == 0 {
            "About the same as comparable \(neighborhoodName) rents"
        } else {
            "\(percent)% \(difference < 0 ? "below" : "above") comparable \(neighborhoodName) rents"
        }
        return phrase + " · " + DisplayFormat.month(asOf)
    }
}

extension UnitRent {
    /// "$1,300 per bedroom", or "$1,600 a month" for studios.
    var amountText: String? {
        rentPerBedroom.map { DisplayFormat.money($0) + (unitType == .studio ? " a month" : " per bedroom") }
    }

    /// "$1,300 per bedroom, 2-bedroom units"
    var rentLine: String? { amountText.map { "\($0), \(unitType.unitsName)" } }

    /// "Rent as of Aug 2026"
    var asOfLine: String { "Rent as of \(DisplayFormat.month(asOf))" }
}

/// Everything the screens show about one building, computed from the catalog (data spec 5 and 7).
struct BuildingAssessment: Sendable, Identifiable {
    enum State: String, Sendable {
        case graded, partial, notInspected
    }

    enum RowLine: String, Sendable {
        case critical, reinspection, none
    }

    let building: Building
    let neighborhood: Neighborhood
    let state: State
    /// The grading inspection, the newest full record of a partial, or the City record of a City-only partial.
    let basis: Inspection?
    /// The full inspection that "Since the last grade" counts from; nil for City-only and not inspected.
    let anchor: Inspection?
    let evaluation: GradeCalculator.Evaluation?
    let ownerChecklist: Inspection?
    let partialReasons: [PartialReason]
    /// Non-checklist inspections newer than the anchor, newest first.
    let later: [Inspection]
    /// Unresolved critical findings from every non-checklist inspection, newest inspection first.
    let openCriticals: [LocatedFinding]
    let topFinding: LocatedFinding?
    let value: ValueState
    let valueBucket: ValueBucket?
    let rentComparison: RentComparison?
    let inspectionResults: [(inspection: Inspection, result: InspectionResult)]
    let snapshotDate: CalendarDate
    private let categoryWeights: [CategoryID: Int]
    private let valueConfig: ValueConfig

    var id: String { building.id }

    init(building: Building, catalog: Catalog) {
        let calculator = GradeCalculator(grading: catalog.grading)
        let asOf = catalog.snapshotDate
        let sorted = building.inspections.sorted(by: Inspection.newestFirst)
        let fulls = sorted.filter { $0.basis.isFull }
        let cities = sorted.filter { $0.basis.isCity }
        let graded = fulls.first { calculator.evaluate($0, asOf: asOf).isComplete }

        self.building = building
        self.neighborhood = catalog.neighborhood(building.neighborhoodId)!
        self.snapshotDate = asOf

        if let graded {
            state = .graded
            basis = graded
            anchor = graded
            partialReasons = []
        } else if let newest = fulls.first {
            state = .partial
            basis = newest
            anchor = newest
            partialReasons = Self.partialReasons(newest, calculator: calculator, asOf: asOf)
        } else if let newest = cities.first {
            state = .partial
            basis = newest
            anchor = nil
            partialReasons = [.cityOnly]
        } else {
            state = .notInspected
            basis = nil
            anchor = nil
            partialReasons = []
        }
        evaluation = basis.map { calculator.evaluate($0, asOf: asOf) }
        ownerChecklist = state == .notInspected ? sorted.first { $0.basis == .ownerChecklist } : nil

        let anchorIndex = anchor.flatMap { anchor in sorted.firstIndex { $0.id == anchor.id } } ?? sorted.count
        later = sorted.prefix(anchorIndex).filter { $0.basis != .ownerChecklist }

        let weights = Dictionary(uniqueKeysWithValues: catalog.grading.categories.map { ($0.id, $0.weight) })
        categoryWeights = weights
        openCriticals = sorted
            .filter { $0.basis != .ownerChecklist }
            .flatMap { inspection in
                Self.ordered(inspection.findings, weights: weights)
                    .filter { $0.severity == .critical && !$0.isResolved }
                    .map { LocatedFinding(finding: $0, inspection: inspection) }
            }

        let current = ([anchor].compactMap { $0 } + later)
            .flatMap { inspection in inspection.findings.map { LocatedFinding(finding: $0, inspection: inspection) } }
            .filter { !$0.finding.isResolved }
        let currentIDs = Set(current.map(\.id))
        topFinding = (current + openCriticals.filter { !currentIDs.contains($0.id) })
            .min { Self.isMoreSerious($0.finding, than: $1.finding, weights: weights) }

        valueConfig = catalog.valueForRent
        let valueResult = Self.value(
            unitType: building.primaryUnitType, building: building, neighborhood: neighborhood, state: state,
            letter: evaluation?.letter, hasOpenCritical: !openCriticals.isEmpty, config: valueConfig, asOf: asOf
        )
        value = valueResult.state
        valueBucket = valueResult.bucket
        rentComparison = valueResult.comparison

        inspectionResults = sorted.map { inspection in
            (inspection, Self.historicalResult(inspection, calculator: calculator))
        }
    }

    // MARK: - Grade card

    var grade: Grade? { state == .graded ? evaluation?.letter : nil }
    var capped: Bool { state == .graded && evaluation?.capped == true }
    var displayedScore: Int? { state == .graded ? evaluation?.displayedScore : nil }
    var isCityOnly: Bool { state == .partial && anchor == nil }

    /// "City complaint inspection, Nov 2026" when the top finding comes from a City inspection.
    var topFindingSource: String? {
        topFinding.flatMap { $0.inspection.basis.isCity ? $0.inspection.groupTitle : nil }
    }

    /// The grading inspection's first critical finding, behind the cap.
    var capFinding: Finding? {
        capped ? basis?.findings.first { $0.severity == .critical } : nil
    }

    /// "Grade B", "Partial inspection record", "Not yet inspected"
    var stateText: String {
        switch state {
        case .graded: "Grade \(grade!.rawValue)"
        case .partial: "Partial inspection record"
        case .notInspected: "Not yet inspected"
        }
    }

    /// "Grade B, 85 out of 100"
    var badgeAccessibilityLabel: String {
        guard let displayedScore else { return stateText }
        return "\(stateText), \(displayedScore) out of 100"
    }

    /// "Based on a Housing Commission inspection · Oct 2026"
    var basisLine: String? {
        basis.map { "\($0.basis.basisLine) · \(DisplayFormat.month($0.inspectedOn.yearMonth))" }
    }

    /// "3 of 12 units and common areas inspected"
    var scopeLine: String? {
        guard let scope = basis?.scope else { return nil }
        let units = "\(scope.unitsInspected) of \(building.unitsTotal) units"
        return scope.commonAreas ? "\(units) and common areas inspected" : "\(units) inspected. Common areas not inspected."
    }

    /// Data spec 7.11: "Critical finding: smoke alarm missing"
    var criticalLine: String? {
        openCriticals.first.map { "Critical finding: " + ($0.finding.shortTitle ?? $0.finding.title.lowercasingFirstLetter) }
    }

    /// Data spec 7.4: corrections to the grading inspection's own findings.
    var correctionsLine: String? {
        guard state == .graded, let basis else { return nil }
        let corrected = basis.findings.filter { $0.correctedOn.map { $0 > basis.inspectedOn } == true }
        let verified = corrected.count { $0.status == .correctedVerified }
        let ownerFixed = corrected.count { $0.status == .ownerReportsFixed }
        let parts = [
            verified > 0 ? "\(verified) \(verified == 1 ? "finding" : "findings") corrected and verified" : nil,
            ownerFixed > 0 ? "\(ownerFixed) owner-reported \(ownerFixed == 1 ? "fix" : "fixes") not yet verified" : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : "Since the last grade: " + parts.joined(separator: ", ")
    }

    /// Findings from City inspections newer than the grade.
    var findingsSinceGrade: [Finding] {
        later.filter { $0.basis.isCity }.flatMap(\.findings)
    }

    /// Data spec 7.11: "Since the last grade: 1 new finding · 1 open"
    var sinceLastGradeLine: String? {
        let findings = findingsSinceGrade
        guard state == .graded, !findings.isEmpty else { return nil }
        let open = findings.count { !$0.isResolved }
        return "Since the last grade: \(findings.count) new \(findings.count == 1 ? "finding" : "findings") · \(open) open"
    }

    /// Data spec 7.12: shown while the request is newer than the anchoring full inspection.
    var reinspectionRequestedOn: CalendarDate? {
        guard let requested = building.reinspectionRequestedOn, let anchor, anchor.inspectedOn < requested else { return nil }
        return requested
    }

    /// "Commission reinspection requested · Dec 2"
    var reinspectionLine: String? {
        reinspectionRequestedOn.map { "Commission reinspection requested · " + DisplayFormat.day($0, omittingYear: snapshotDate.year) }
    }

    /// The grading inspection's findings in data spec 7.4 order.
    var basisFindings: [Finding] {
        guard let basis else { return [] }
        return ordered(basis.findings)
    }

    /// Any inspection's findings in data spec 7.4 order.
    func ordered(_ findings: [Finding]) -> [Finding] {
        Self.ordered(findings, weights: categoryWeights)
    }

    // MARK: - Value, rent and readiness

    var primaryRent: UnitRent? { building.rent(building.primaryUnitType) }

    /// Data spec 7.1 for one unit type: the summary uses the primary type, the "By unit type" disclosure each type.
    func value(for unitType: UnitType) -> (state: ValueState, bucket: ValueBucket?, comparison: RentComparison?) {
        Self.value(
            unitType: unitType, building: building, neighborhood: neighborhood, state: state,
            letter: evaluation?.letter, hasOpenCritical: !openCriticals.isEmpty, config: valueConfig, asOf: snapshotDate
        )
    }

    /// Data spec 7.9, shown when there are no readiness results.
    var readinessLine: String {
        state == .notInspected ? "Not yet inspected" : "Not assessed in this inspection"
    }

    // MARK: - Rows

    /// Data spec 7.5, line 3.
    var rowSummary: String {
        switch state {
        case .graded:
            let inspected = "Inspected " + DisplayFormat.month(basis!.inspectedOn.yearMonth)
            return value.isRated ? "\(value.text) · \(inspected)" : inspected
        case .partial:
            return "Partial inspection record · Inspected " + DisplayFormat.month(basis!.inspectedOn.yearMonth)
        case .notInspected:
            return "Not yet inspected · " + (primaryRent?.amountText ?? "Rent not available")
        }
    }

    /// Data spec 7.5, line 4: critical wins over reinspection.
    var rowLine: RowLine {
        if !openCriticals.isEmpty { return .critical }
        return reinspectionRequestedOn == nil ? .none : .reinspection
    }

    // MARK: - Student history

    /// Entries shown on building pages: disputed ones stay hidden.
    var visibleHistory: [HistoryEntry] {
        building.publicHistory
            .filter { $0.verification != .disputed }
            .sorted { $0.reportedOn != $1.reportedOn ? $0.reportedOn > $1.reportedOn : $0.id < $1.id }
    }

    /// Buildings under 8 units, where a single dated report could identify the tenant.
    var isSmallBuilding: Bool { building.unitsTotal < 8 }

    /// Small buildings show reports grouped by season and type; a lone report is held until a second one arrives.
    var historyGroups: [HistoryGroup] {
        Dictionary(grouping: visibleHistory) { HistoryGroup.Key(category: $0.category, season: Season($0.month)) }
            .filter { $0.value.count >= 2 }
            .map { HistoryGroup(key: $0.key, entries: $0.value) }
            .sorted { $0.key.season != $1.key.season ? $0.key.season > $1.key.season : $0.key.category.rawValue < $1.key.category.rawValue }
    }

    /// Data spec 7.7: "This winter: 4 reports · 1 resolved"
    var summaryLine: String? {
        // Its window doesn't follow the season groups, so in a small building it could date a single report.
        guard !isSmallBuilding else { return nil }
        let (start, label): (CalendarDate, String) = switch snapshotDate.month {
        case 11...: (CalendarDate(year: snapshotDate.year, month: 11, day: 1), "This winter")
        case ...3: (CalendarDate(year: snapshotDate.year - 1, month: 11, day: 1), "This winter")
        default: (snapshotDate.adding(months: -12), "Past 12 months")
        }
        let counted = visibleHistory.filter { start <= $0.reportedOn && $0.reportedOn <= snapshotDate }
        guard counted.count >= 3 else { return nil }
        let resolved = counted.count { $0.status == .resolved }
        return "\(label): \(counted.count) reports · \(resolved) resolved"
    }
}

/// A season of the year; winter runs December to February and takes the year of its December.
struct Season: Hashable, Comparable, Sendable {
    let year: Int
    /// 0 spring, 1 summer, 2 fall, 3 winter.
    let index: Int

    init(_ month: YearMonth) {
        index = (month.month + 9) % 12 / 3
        year = month.month <= 2 ? month.year - 1 : month.year
    }

    /// "Fall 2026", "Winter 2026 to 2027"
    var name: String {
        index == 3 ? "Winter \(year) to \(year + 1)" : "\(["Spring", "Summer", "Fall"][index]) \(year)"
    }

    static func < (lhs: Season, rhs: Season) -> Bool {
        (lhs.year, lhs.index) < (rhs.year, rhs.index)
    }
}

/// Small-building reports of one type in one season.
struct HistoryGroup: Sendable, Identifiable {
    struct Key: Hashable, Sendable {
        let category: IssueCategory
        let season: Season
    }

    let key: Key
    let entries: [HistoryEntry]

    var id: Key { key }

    /// "Heating · Fall 2026"
    var title: String { "\(key.category.displayName) · \(key.season.name)" }

    /// "2 reports · 1 resolved"
    var countLine: String {
        "\(entries.count) reports · \(entries.count { $0.status == .resolved }) resolved"
    }
}

// MARK: - Rules

private extension BuildingAssessment {
    static func partialReasons(_ inspection: Inspection, calculator: GradeCalculator, asOf: CalendarDate) -> [PartialReason] {
        let evaluation = calculator.evaluate(inspection, asOf: asOf)
        var reasons: [PartialReason] = []
        if evaluation.weightedCoverage < calculator.grading.coverage.minWeightedCoverage - 1e-9 {
            reasons.append(.lowCoverage(percent: Int(floor(evaluation.weightedCoverage * 100 + 1e-9))))
        }
        if !evaluation.criticalChecksAssessed { reasons.append(.missingCritical) }
        if !inspection.scope.commonAreas { reasons.append(.noCommonAreas) }
        if !evaluation.isCurrent {
            let atIssue = calculator.evaluate(inspection, asOf: inspection.inspectedOn)
            reasons.append(.stale(completeAtIssue: atIssue.isComplete))
        }
        return reasons
    }

    /// Data spec 5.4: a record is judged at its own date, so it is never stale.
    static func historicalResult(_ inspection: Inspection, calculator: GradeCalculator) -> InspectionResult {
        if inspection.basis.isCity { return .city(findingCount: inspection.findings.count) }
        guard inspection.basis.isFull else { return .ownerChecklist }
        let evaluation = calculator.evaluate(inspection, asOf: inspection.inspectedOn)
        guard evaluation.isComplete, let letter = evaluation.letter, let score = evaluation.displayedScore else { return .partial }
        return .graded(letter, score: score)
    }

    /// Data spec 7.4 Findings order.
    static func ordered(_ findings: [Finding], weights: [CategoryID: Int]) -> [Finding] {
        func group(_ finding: Finding) -> Int {
            switch (finding.status, finding.severity) {
            case (.open, .critical): 0
            case (.ownerReportsFixed, .critical): 1
            case (.open, .standard): 2
            case (.open, .readiness): 3
            case (.ownerReportsFixed, _): 4
            case (.correctedVerified, _): 5
            }
        }
        return findings.sorted { lhs, rhs in
            let (left, right) = (group(lhs), group(rhs))
            if left != right { return left < right }
            if left == 2 {
                let (leftWeight, rightWeight) = (weights[lhs.category]!, weights[rhs.category]!)
                if leftWeight != rightWeight { return leftWeight > rightWeight }
                if lhs.observedOn != rhs.observedOn { return lhs.observedOn > rhs.observedOn }
            }
            return lhs.id < rhs.id
        }
    }

    /// Top finding order: critical first, then category weight, then the newest, then id.
    static func isMoreSerious(_ lhs: Finding, than rhs: Finding, weights: [CategoryID: Int]) -> Bool {
        let (leftCritical, rightCritical) = (lhs.severity == .critical, rhs.severity == .critical)
        if leftCritical != rightCritical { return leftCritical }
        let (leftWeight, rightWeight) = (weights[lhs.category]!, weights[rhs.category]!)
        if leftWeight != rightWeight { return leftWeight > rightWeight }
        if lhs.observedOn != rhs.observedOn { return lhs.observedOn > rhs.observedOn }
        return lhs.id < rhs.id
    }

    /// Data spec 7.1 and 7.2.
    static func value(
        unitType: UnitType, building: Building, neighborhood: Neighborhood, state: State, letter: Grade?,
        hasOpenCritical: Bool, config: ValueConfig, asOf: CalendarDate
    ) -> (state: ValueState, bucket: ValueBucket?, comparison: RentComparison?) {
        if state == .notInspected { return (.rentOnly, nil, nil) }
        if hasOpenCritical { return (.unavailableOpenSafetyIssue, nil, nil) }
        guard state == .graded, let letter else { return (.unavailableNoFullGrade, nil, nil) }
        guard let rent = building.rent(unitType),
              let comparable = neighborhood.comparable(unitType)
        else { return (.unavailableNotEnoughData, nil, nil) }
        guard rent.asOf.firstDay.isCurrent(months: config.maxRentAgeMonths, asOf: asOf),
              comparable.asOf.firstDay.isCurrent(months: config.maxRentAgeMonths, asOf: asOf)
        else { return (.unavailableOutOfDate, nil, nil) }
        guard let amount = rent.rentPerBedroom,
              rent.sampleCount >= config.minBuildingRentCount, comparable.count >= config.minComparableCount
        else { return (.unavailableNotEnoughData, nil, nil) }

        let median = comparable.medianRentPerBedroom
        let bucket: ValueBucket = amount * 100 <= median * config.belowMaxPercent ? .below
            : amount * 100 <= median * config.typicalMaxPercent ? .typical : .above
        let difference = amount - median
        let comparison = RentComparison(
            percent: (abs(difference) * 100 + median / 2) / median,
            difference: difference,
            neighborhoodName: neighborhood.name,
            asOf: comparable.asOf
        )
        return (config.label(grade: letter, bucket: bucket), bucket, comparison)
    }
}

extension String {
    var lowercasingFirstLetter: String {
        prefix(1).lowercased() + dropFirst()
    }
}
