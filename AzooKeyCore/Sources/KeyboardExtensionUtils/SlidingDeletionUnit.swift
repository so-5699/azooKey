import Foundation

public struct SlidingDeletionUnit: Equatable, Sendable {
    public var displayText: String
    public var source: String

    public init(displayText: String, source: String) {
        self.displayText = displayText
        self.source = source
    }

    public static func units(in text: String, limit: Int = 200) -> [Self] {
        var units: [Self] = []
        var rest = text
        var total = 0
        while !rest.isEmpty {
            let count = BunsetsuBoundary.trailingCount(in: rest)
            total += count
            guard count > 0, total <= limit || units.isEmpty else {
                break
            }
            let unit = String(rest.suffix(count))
            units.append(.init(displayText: unit, source: unit))
            rest.removeLast(count)
        }
        return units
    }
}
