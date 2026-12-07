import Foundation

/// Data spec section 5: scores one inspection against the grading rules.
struct GradeCalculator: Sendable {
    let grading: Grading

    struct CategoryScore: Sendable {
        let category: GradingCategory
        let points: Double
        let assessed: Int
        let applicable: Int

        var coverage: Double { Double(assessed) / Double(applicable) }
    }

    struct Evaluation: Sendable {
        let score: Double?
        let weightedCoverage: Double
        let criticalChecksAssessed: Bool
        let isCurrent: Bool
        let isComplete: Bool
        let letter: Grade?
        let capped: Bool

        /// Rounded down, so the shown number never contradicts the letter.
        var displayedScore: Int? { score.map { Int(floor($0 + 1e-9)) } }
    }

    private static let epsilon = 1e-9

    /// Nil when the category has no applicable checks and drops out.
    func categoryScore(_ category: GradingCategory, in inspection: Inspection) -> CategoryScore? {
        let result = inspection.result(category.id)
        let applicable = category.checkCount - result.notApplicable
        guard applicable > 0 else { return nil }
        let earned = Double(result.passed) + grading.partialCredit * Double(result.partial)
        return CategoryScore(
            category: category,
            points: Double(category.weight) * earned / Double(applicable),
            assessed: applicable - result.notAssessed,
            applicable: applicable
        )
    }

    func evaluate(_ inspection: Inspection, asOf: CalendarDate) -> Evaluation {
        let scores = grading.categories.compactMap { categoryScore($0, in: inspection) }
        let totalWeight = Double(scores.reduce(0) { $0 + $1.category.weight })
        let score: Double?
        let weighted: Double
        if totalWeight == 0 {
            score = nil
            weighted = 0
        } else {
            score = 100 * scores.reduce(0) { $0 + $1.points } / totalWeight
            weighted = scores.reduce(0) { $0 + Double($1.category.weight) * $1.coverage } / totalWeight
        }

        let criticalOK = scores
            .filter { $0.category.hasCriticalChecks }
            .allSatisfy { inspection.result($0.category.id).criticalChecksAssessed }
        // Units need the tenant's permission and common areas the owner's.
        let scopeOK = inspection.scope.unitsInspected >= 1 && inspection.scope.commonAreas
        let current = inspection.inspectedOn.isCurrent(months: grading.coverage.maxAgeMonths, asOf: asOf)
        let complete = score != nil
            && weighted >= grading.coverage.minWeightedCoverage - Self.epsilon
            && criticalOK && scopeOK && current

        var letter: Grade?
        var capped = false
        if let score {
            let scoreLetter: Grade = score + Self.epsilon >= Double(grading.thresholds.a) ? .a
                : score + Self.epsilon >= Double(grading.thresholds.b) ? .b : .c
            // Status is ignored: every finding was open when it was observed.
            let criticalAtInspection = inspection.findings.contains { $0.severity == .critical }
            letter = criticalAtInspection ? max(scoreLetter, grading.criticalCap) : scoreLetter
            capped = criticalAtInspection && scoreLetter < grading.criticalCap
        }

        return Evaluation(
            score: score,
            weightedCoverage: weighted,
            criticalChecksAssessed: criticalOK,
            isCurrent: current,
            isComplete: complete,
            letter: letter,
            capped: capped
        )
    }
}
