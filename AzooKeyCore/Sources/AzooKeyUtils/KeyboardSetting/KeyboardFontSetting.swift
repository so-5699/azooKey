import Foundation
import KeyboardViews
import SwiftUI

extension KeyboardFont: Savable {
    typealias SaveValue = String
    var saveValue: String {
        rawValue
    }

    static func get(_ value: Any) -> KeyboardFont? {
        (value as? String).flatMap(Self.init(rawValue:))
    }
}

public struct KeyboardFontSetting: KeyboardSettingKey, StoredInUserDefault {
    public static let title: LocalizedStringKey = "キーボードのフォント"
    public static let explanation: LocalizedStringKey = "キーと変換候補の文字のフォントを選びます。"
    public static let defaultValue: KeyboardFont = .system
    public static let key = "keyboard_font"

    @MainActor public static var value: KeyboardFont {
        get {
            SharedStore.userDefaults.object(forKey: key).flatMap(KeyboardFont.get) ?? defaultValue
        }
        set {
            SharedStore.userDefaults.set(newValue.saveValue, forKey: key)
        }
    }
}
