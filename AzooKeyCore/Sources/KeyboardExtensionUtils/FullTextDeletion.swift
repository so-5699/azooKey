import Foundation

@MainActor public final class FullTextDeletion {
    private static let maxBlankLines = 1000
    private static let blankLineMoves = [
        Array(repeating: 1, count: 200),
        Array(repeating: 1, count: 61),
        Array(repeating: 50, count: maxBlankLines / 50) + Array(repeating: 1, count: 50),
    ]

    private let manager: DisplayedTextManager
    private let documentIdentifier: UUID?
    private let sleep: (Duration) async -> Void
    private var textAfterEnd: String?
    private var deletedText = ""

    public init(manager: DisplayedTextManager, sleep: @escaping (Duration) async -> Void = { try? await Task.sleep(for: $0) }) {
        self.manager = manager
        self.sleep = sleep
        self.documentIdentifier = manager.documentIdentifier
    }

    public func explainsChange(center: String, right: String) -> Bool {
        center.isEmpty && (self.textAfterEnd == nil || self.textAfterEnd == right)
    }

    public func run(didReachEnd: (_ hasMoved: Bool) -> Void, didDelete: (_ deletedText: String) -> Void) async {
        guard !Task.isCancelled else {
            return
        }
        let initialContext = self.manager.surroundingContext()
        var context: [String?] = []
        var hasMoved = false
        while true {
            let current = self.manager.surroundingContext()
            hasMoved = hasMoved || current != initialContext
            if current == context {
                let movesFurther = await self.movesPastBlankLines(from: current)
                guard self.canContinue else {
                    return
                }
                guard movesFurther else {
                    break
                }
                continue
            }
            context = current
            self.manager.moveCursor(count: max(1, self.manager.documentContextAfterInput?.count ?? 0))
            await self.waitForChange(from: current, attempts: 10)
            guard self.canContinue else {
                return
            }
        }
        self.textAfterEnd = self.manager.documentContextAfterInput ?? ""
        didReachEnd(hasMoved)

        while true {
            let before = self.manager.documentContextBeforeInput() ?? ""
            let isAtLineStart = before.last == "\n"
            var text = self.manager.deleteBackwardRecordingText(count: isAtLineStart ? 1 : min(200, before.count))
            if text.isEmpty, isAtLineStart {
                text = await self.deleteBlankLinesAfterFirstDeletion(didDelete: didDelete)
            }
            guard !text.isEmpty else {
                return
            }
            self.deletedText = text + self.deletedText
            didDelete(self.deletedText)
            let current = self.manager.surroundingContext()
            if (current[0] ?? "").isEmpty {
                await self.waitForChange(from: current, attempts: 50)
            } else {
                await Task.yield()
            }
            guard self.canContinue, (self.manager.documentContextAfterInput ?? "") == self.textAfterEnd else {
                return
            }
        }
    }

    public func deletePastedText(_ text: String, contextBeforePaste: String) async {
        self.textAfterEnd = self.manager.documentContextAfterInput ?? ""
        let visibleText = Self.withoutAddedBreak(self.manager.documentContextBeforeInput() ?? "")
        guard !visibleText.isEmpty, !contextBeforePaste.hasSuffix(visibleText) else {
            return
        }
        var rest = text[...]
        while !rest.isEmpty {
            guard self.canContinue, (self.manager.documentContextAfterInput ?? "") == self.textAfterEnd else {
                return
            }
            let context = self.manager.surroundingContext()
            let count = min(200, Self.visibleCount(of: rest, in: self.manager.documentContextBeforeInput() ?? ""))
            guard count > 0 else {
                await self.waitForChange(from: context, attempts: 50)
                guard self.manager.surroundingContext() != context else {
                    return
                }
                continue
            }
            self.manager.deleteBackward(count: count)
            rest = rest.dropLast(count)
            await Task.yield()
            await self.waitForChange(from: context, attempts: 10)
        }
    }

    private static func withoutAddedBreak(_ context: String) -> String {
        context.hasPrefix("\n ") ? String(context.dropFirst(2)) : context
    }

    private static func visibleCount(of rest: Substring, in context: String) -> Int {
        for visibleText in [context, withoutAddedBreak(context)] {
            if visibleText.hasSuffix(rest) {
                return rest.count
            }
            if rest.hasSuffix(visibleText) {
                return visibleText.count
            }
        }
        return 0
    }

    private func movesPastBlankLines(from context: [String?]) async -> Bool {
        guard context[0]?.last == "\n", (context[1] ?? "").isEmpty else {
            return false
        }
        for offsets in Self.blankLineMoves {
            for offset in offsets {
                self.manager.moveCursor(utf16Offset: offset)
            }
            await self.waitForChange(from: context, attempts: 10)
            guard self.canContinue else {
                return false
            }
            if self.manager.surroundingContext() != context {
                return true
            }
        }
        return false
    }

    private func deleteBlankLinesAfterFirstDeletion(didDelete: (_ deletedText: String) -> Void) async -> String {
        let context = self.manager.surroundingContext()
        for count in 1 ... Self.maxBlankLines {
            didDelete(String(repeating: "\n", count: count) + self.deletedText)
            await self.waitForChange(from: context, attempts: count == 1 ? 10 : 3)
            guard self.canContinue else {
                return ""
            }
            if self.manager.surroundingContext() != context {
                return String(repeating: "\n", count: count)
            }
            self.manager.deleteBackward(count: 1)
        }
        didDelete(self.deletedText)
        return ""
    }

    private var canContinue: Bool {
        !Task.isCancelled && (self.manager.selectedText ?? "").isEmpty && self.manager.documentIdentifier == self.documentIdentifier
    }

    private func waitForChange(from context: [String?], attempts: Int) async {
        for _ in 0 ..< attempts where self.manager.surroundingContext() == context && !Task.isCancelled {
            await self.sleep(.milliseconds(10))
        }
    }
}
