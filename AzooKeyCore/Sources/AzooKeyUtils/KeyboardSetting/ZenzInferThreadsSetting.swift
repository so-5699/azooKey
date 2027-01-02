//
//  ZenzInferThreadsSetting.swift
//  AzooKeyUtils
//
//  ZenzInferバックエンドの推論スレッド数を切り替えるための設定。
//  小さいモデルではスレッド同期の負荷が勝つ場合があるため、実機で
//  比べられるよう選択式にしている。AZKKC側の Zenz が同じキー
//  (zenzinfer_threads) を App Group の UserDefaults から直接読む。
//

import Foundation
import SwiftUI

public struct ZenzInferThreadsSettingKey: KeyboardSettingKey, StoredInUserDefault {
    public enum Value: Int, Sendable {
        case two = 2
        case three = 3
        case four = 4
        case six = 6
    }

    public static let title: LocalizedStringKey = "ZenzInferのスレッド数"
    public static let explanation: LocalizedStringKey = "ZenzInferの推論に使うスレッド数を調整します。変更は次の変換から反映されます。端末によって最適な数が異なるため、体感速度を比べて選んでください。"
    public static let defaultValue: Value = .four
    public static let key: String = "zenzinfer_threads"

    @MainActor
    static func get() -> Value? {
        let object = SharedStore.userDefaults.object(forKey: key)
        if let object, let value = object as? Int {
            return Value(rawValue: value)
        }
        return nil
    }

    @MainActor
    static func set(newValue: Value) {
        SharedStore.userDefaults.set(newValue.rawValue, forKey: key)
    }

    @MainActor
    public static var value: Value {
        get { get() ?? defaultValue }
        set { set(newValue: newValue) }
    }
}

public extension KeyboardSettingKey where Self == ZenzInferThreadsSettingKey {
    static var zenzInferThreads: Self { .init() }
}
