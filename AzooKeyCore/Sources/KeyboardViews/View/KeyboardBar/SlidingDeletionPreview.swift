import SwiftUI

struct SlidingDeletionPreview<Extension: ApplicationSpecificKeyboardViewExtension>: View {
    let deletion: SlidingDeletion
    let height: CGFloat
    @Environment(Extension.Theme.self) private var theme

    private func line(_ text: String) -> Text {
        Text(verbatim: text.replacing(#/\R/#, with: "↵"))
    }

    private var deletesWholeField: Bool {
        deletion.deletesAll && !deletion.isSelection
    }

    var body: some View {
        HStack(spacing: 2) {
            if deletesWholeField {
                Text("入力欄の文字を全部消す")
                    .minimumScaleFactor(0.7)
            } else {
                line(deletion.remainingText)
                    .truncationMode(.head)
                Capsule()
                    .fill(theme.resultTextColor.color)
                    .frame(width: 2, height: height * 0.5)
                line(deletion.deletedText)
                    .strikethrough(color: .red)
                    .opacity(0.6)
                    .truncationMode(.tail)
            }
        }
        .lineLimit(1)
        .font(Design.fonts.resultViewFont(theme: theme, userSizePrefrerence: Extension.SettingProvider.resultViewFontSize, fontSize: height * 0.38, font: Extension.SettingProvider.keyboardFont))
        .foregroundStyle(theme.resultTextColor.color)
        .padding(.leading, 12)
        .padding(.trailing, max(12, deletion.trailingInset))
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(deletesWholeField ? Text("入力欄の文字を全部消す") : Text(verbatim: deletion.deletedText))
    }
}

struct SlidingDeletionPreviewModifier<Extension: ApplicationSpecificKeyboardViewExtension>: ViewModifier {
    let height: CGFloat
    @EnvironmentObject private var variableStates: VariableStates

    func body(content: Content) -> some View {
        content
            .opacity(variableStates.slidingDeletion == nil ? 1 : 0)
            .overlay {
                if let deletion = variableStates.slidingDeletion {
                    SlidingDeletionPreview<Extension>(deletion: deletion, height: height)
                }
            }
    }
}
