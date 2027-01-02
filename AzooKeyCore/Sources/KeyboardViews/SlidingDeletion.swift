import Foundation
import KeyboardExtensionUtils

struct SlidingDeletion: Equatable {
    var units: [SlidingDeletionUnit]
    var isSelection = false
    var steps = 0 {
        didSet {
            self.hasAdvanced = self.hasAdvanced || self.steps > 0
        }
    }
    var deletesAll = false {
        didSet {
            self.hasAdvanced = self.hasAdvanced || self.deletesAll
        }
    }
    var trailingInset: CGFloat = 0
    private(set) var hasAdvanced = false

    static let stepWidth: CGFloat = 36
    static let flickDuration: TimeInterval = 0.2

    static func steps(offset: CGFloat, threshold: CGFloat, elapsed: TimeInterval) -> Int {
        guard offset >= threshold else {
            return 0
        }
        return elapsed < self.flickDuration ? 1 : 1 + Int((offset - threshold) / self.stepWidth)
    }

    var selectedUnits: [SlidingDeletionUnit] {
        Array(self.units.prefix(self.deletesAll ? self.units.count : self.steps))
    }

    var deletedText: String {
        Self.text(self.selectedUnits[...])
    }

    var remainingText: String {
        Self.text(self.units.dropFirst(self.selectedUnits.count))
    }

    private static func text(_ units: ArraySlice<SlidingDeletionUnit>) -> String {
        units.reversed().map(\.displayText).joined()
    }
}
